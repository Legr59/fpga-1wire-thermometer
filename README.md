# 🌡️ FPGA 1-Wire Digital Thermometer — DS18S20

> **Projet de Conception Synchrone des Systèmes Numériques**
> ENSEEIHT — Semestre 8 — Architecture des Systèmes Numériques (2025-2026)

---

## 📋 Table des matières

1. [Contexte du Projet](#contexte-du-projet)
2. [Architecture Globale](#architecture-globale)
3. [Modules Détaillés](#modules-détaillés)
4. [Protocole 1-Wire](#protocole-1-wire)
5. [Machine à États Maître](#machine-à-états-maître)
6. [Gestion de l'Affichage](#gestion-de-laffichage)
7. [Blocs Utilitaires](#blocs-utilitaires)
8. [Testbenches & Validation](#testbenches--validation)
9. [Plateforme Matérielle](#plateforme-matérielle)
10. [Compétences Mobilisées](#compétences-mobilisées)

---

## Contexte du Projet

Ce projet consiste en la **conception et l'implémentation complète d'un thermomètre numérique** basé sur le protocole **1-Wire** de Dallas/Maxim, déployé sur une carte FPGA **Nexys A7 (Artix-7 100T)**.

Le système communique avec un capteur de température **DS18S20** (ou son émulateur) via un bus série bidirectionnel à fil unique (1-Wire), gère l'intégralité du protocole de communication (initialisation, commandes ROM, conversion de température, lecture du scratchpad), et affiche le résultat en **degrés Celsius sur les afficheurs 7-segments** de la carte.

### Objectifs Pédagogiques

- Conception **modulaire et hiérarchique** d'un système numérique complexe
- Implémentation de **machines à états finis (FSM)** synchrones robustes
- Respect strict des **contraintes temporelles** d'un protocole série industriel
- Gestion de la **métastabilité** (resynchronisation double bascule)
- **Vérification fonctionnelle** par testbenches exhaustifs avec émulateur

---

## Architecture Globale

Le système est structuré en **couches hiérarchiques** distinctes :

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Top.vhd (Top Level)                         │
│                                                                     │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │                    Master_protocol.vhd                       │   │
│  │         FSM Maître : IDLE→INIT→WRITE→WAIT→READ              │   │
│  │              ROM : 0xCC, 0x44, 0xCC, 0xBE                   │   │
│  └──────┬──────────────┬─────────────────┬──────────────────────┘   │
│         │              │                 │                          │
│  ┌──────▼──────┐ ┌─────▼───────┐  ┌─────▼───────┐                 │
│  │  Init.vhd   │ │ Top_Write   │  │  Read.vhd   │                 │
│  │  Reset &    │ │  ┌───────┐  │  │  9-bit LSB  │                 │
│  │  Presence   │ │  │Write  │  │  │  first read │                 │
│  │  7 états    │ │  │Control│  │  │  6 états    │                 │
│  │  500µs Tx   │ │  └───┬───┘  │  │  62µs/slot  │                 │
│  │  15-60µs Rx │ │  ┌───▼───┐  │  └──────┬──────┘                 │
│  └─────────────┘ │  │ Write │  │         │                         │
│                  │  │ (bit) │  │  ┌──────▼──────────┐              │
│                  │  └───────┘  │  │Gestion_Affichage│              │
│                  └─────────────┘  │  BCD + 7-seg    │              │
│                                   │  Mux 1kHz       │              │
│  ┌─────────────────────────────┐  └─────────────────┘              │
│  │       Blocs Utilitaires     │                                   │
│  │  time_generation  Reset_gen │                                   │
│  │  Resynchro    tristate_buf  │                                   │
│  └─────────────────────────────┘                                   │
└─────────────────────────────────────────────────────────────────────┘
```

### Combinaison Open-Drain

Le signal de sortie 1-Wire est un **ET logique** des trois pilotes (Init, Write, Read) :
```vhdl
sig_onewire_out_comb <= sig_onewire_init AND sig_onewire_write AND sig_onewire_read;
```
Ce mécanisme imite le comportement open-drain du bus physique.

---

## Modules Détaillés

### 1. `Init.vhd` — Initialisation 1-Wire (Reset & Presence Pulse)

Ce module implémente la séquence critique d'initialisation du protocole 1-Wire.

**États de la FSM (7 états) :**

```
IDLE → WRITE → VERIF_REMONTEE → ATTENTE_REPONSE → VERIF_REPONSE → DONE → (retour IDLE)
                    ↓                   ↓
                  ERROR ──────────→ (retour IDLE après 500µs)
```

**Séquence temporelle :**
1. **WRITE** : Le maître tire le bus à `'0'` pendant **500 µs** (50 × 10µs)
2. **VERIF_REMONTEE** : Le maître relâche → attend que le slave tire dans **15–60 µs**
3. **ATTENTE_REPONSE** : Le slave maintient le bus à `'0'` pendant **60–240 µs** (presence pulse)
4. **VERIF_REPONSE** : Attente que le temps total atteigne 500 µs
5. **DONE** : Signal `INIT_DONE` émis pendant un cycle de 10µs
6. **ERROR** : En cas de timeout, attente de 500µs pour stabiliser le bus

### 2. `Write.vhd` — Écriture d'un Bit

Gère l'écriture d'un seul bit sur le bus 1-Wire selon les timings du protocole :

| Bit | Action | Timing |
|-----|--------|--------|
| `'0'` | Bus à `'0'` pendant 59 µs | Le slave échantillonne dans les 15µs → lit '0' |
| `'1'` | Bus à `'0'` pendant 10 µs, puis relâche 56 µs | Le slave échantillonne après 15µs → lit '1' |

**Inter-slot** de 2 µs entre chaque bit. **7 états** : IDLE, LATCH, FORCE_ZERO, IMPULSION_UN, RELACHE_UN, INTER_SLOT, DONE.

### 3. `Write_control.vhd` — Sérialisation Octet → Bits

Contrôleur FSM qui :
- Latche l'octet entrant (`Octet_in`)
- Itère sur les 8 bits (**LSB first**, conforme au protocole 1-Wire)
- Pilote le module `Write` bit par bit
- Signale `Write_octet_DONE` quand les 8 bits sont envoyés

### 4. `Top_Write.vhd` — Wrapper Écriture Octet

Instancie et interconnecte `Write` et `Write_control` :
```
Interface : start_write + data_byte[7:0] → byte_done + onewire_out_clk100
```

### 5. `Read.vhd` — Lecture de 9 Bits Complets

Lit 9 bits consécutifs (format DS18S20 : 8 bits de température + 1 bit de signe).

**Timing par slot de lecture :**
- **2 µs** : Le maître tire le bus à `'0'` (initiation du slot)
- **10 µs** : Attente après relâche (le slave place son bit)
- **Échantillonnage** : Lecture de `onewire_in_clk100` à ~12 µs
- **48 µs** : Complétion du slot à 60 µs total
- **2 µs** : Inter-slot

**6 états** : IDLE, INIT_SLOT, ATTENTE_ECHANTILLON, FIN_SLOT, INTER_SLOT, DONE.

### 6. `Master_protocol.vhd` — Orchestrateur Global

C'est le **cerveau du système** : il orchestre la séquence complète de mesure.

**ROM de commandes :**
```vhdl
constant CMD_ROM : rom_type := (x"CC", x"44", x"CC", x"BE");
-- Step 0: Skip ROM (0xCC) — Adresse broadcast
-- Step 1: Convert T (0x44) — Lance la conversion
-- Step 2: Skip ROM (0xCC) — 2ème cycle
-- Step 3: Read Scratchpad (0xBE) — Demande lecture
```

**Cycle complet de mesure :**

| Étape | Action | Détail |
|-------|--------|--------|
| 1 | Init | Reset + Presence Pulse (500µs + détection) |
| 2 | Write `0xCC` | Skip ROM — Adresse broadcast |
| 3 | Write `0x44` | Convert T — Lance la conversion |
| 4 | Attente | **800 ms** de conversion température |
| 5 | Init | 2ème Reset + Presence (nouveau cycle) |
| 6 | Write `0xCC` | Skip ROM |
| 7 | Write `0xBE` | Read Scratchpad |
| 8 | Read | 9 bits de température (LSB first) |

**6 états** : IDLE, INIT, WRITE, WAIT_CONV, READ, ERROR.

### 7. `Gestion_Affichage.vhd` — Affichage 7-Segments

Module d'affichage sophistiqué en **3 étapes** :

**Étape 1 — Traitement des données :**
- Extraction du signe (bit 8 = complément à 2)
- Calcul de la valeur absolue (inversion + 1)
- Multiplication par 5 → conversion en dixièmes de degrés

**Étape 2 — Conversion BCD (Double Dabble) :**
- Algorithme "Shift and Add 3" sur 32 cycles d'horloge
- Machine à états : IDLE → LOAD → SHIFT (×32) → DONE_ST

**Étape 3 — Multiplexage d'affichage :**

| Afficheur | Position | Contenu | Point décimal |
|-----------|----------|---------|----------------|
| 0 | Droite | Décimale (1/10 °C) | Non |
| 1 | — | Unités | **Oui** (ex: 27**.**5) |
| 2 | — | Dizaines (blanked si < 10°C) | Non |
| 3 | Gauche | Signe `-` ou centaines | Non |

Rafraîchissement à **1 kHz** (100 MHz / 100 000).

---

## Blocs Utilitaires

### `time_generation.vhd` — Base de Temps

Trois compteurs **indépendants** à partir de l'horloge 100 MHz :

| Signal | Période | Diviseur | Usage |
|--------|---------|----------|-------|
| `clken_1us` | 1 µs | ÷100 | Timing fin Write/Read |
| `clken_10us` | 10 µs | ÷1000 | Timing Init |
| `clken_1ms` | 1 ms | ÷100 000 | Compteur Master Protocol |

### `Reset_gen.vhd` — Générateur de Reset Synchrone

- **Activation asynchrone** : réponse immédiate au bouton reset
- **Relâchement synchrone** : via double bascule pour éviter la métastabilité
- Produit `Reset_sync_clk100` distribué à tous les modules

### `Resynchro.vhd` — Double Bascule de Resynchronisation

- Chaîne de **deux bascules D** en cascade
- Synchronise le signal externe `onewire_in` sur le domaine `clk100`
- Élimine les risques de **métastabilité** liés à l'asynchronisme du bus

### `tristate_buffer.vhd` — Buffer Tri-État (Open-Drain)

```vhdl
onewire_out <= '0' when onewire_out_clk100 = '0' else 'Z';
```
Émule le comportement **open-drain** du bus 1-Wire.

---

## Testbenches & Validation

Le projet inclut **11 testbenches** VHDL pour une couverture complète :

| Testbench | Module testé | Description |
|-----------|-------------|-------------|
| `tb_Init.vhd` | Init | Séquence Reset + Presence avec stimuli du slave |
| `tb_Write.vhd` | Write | Écriture de bits '0' et '1' |
| `tb_Top_Write.vhd` | Top_Write | Écriture d'octets complets |
| `tb_Top_Read.vhd` | Top_Read | Lecture d'octets |
| `tb_Master_protocol.vhd` | Master_protocol | Orchestration complète du cycle |
| `tb_TOP.vhd` | Top (système) | Test d'intégration système |
| `tb_TOP_EMU.vhd` | Top + Émulateur | **Émulateur DS18S20 complet** |
| `tb_Reset_gen.vhd` | Reset_gen | Activation/relâchement du reset |
| `tb_resynchro.vhd` | Resynchro | Vérification de la resynchronisation |
| `tb_time_generation.vhd` | time_generation | Précision des bases de temps |
| `tb_tristate_buffer.vhd` | tristate_buffer | Comportement tri-état |

> Le testbench `tb_TOP_EMU.vhd` intègre un **émulateur comportemental complet du DS18S20** permettant de simuler le système entier sans matériel physique.

---

## Plateforme Matérielle

| Composant | Détails |
|-----------|---------|
| **Carte FPGA** | Nexys A7 (Artix-7 XC7A100T) |
| **Horloge** | 100 MHz |
| **Capteur** | DS18S20 (ou émulateur) via Pmod JA |
| **Affichage** | 4 digits 7-segments (multiplexés) |
| **LEDs** | 16 LEDs pour statuts (data, done, error) |
| **Boutons** | BTNC (start), SW15 (reset) |
| **Contraintes** | `nexys_a7_adc_100T.xdc` |

### Mappage I/O
- **Pmod JA4** : `onewire_in` (entrée bus 1-Wire)
- **Pmod JA10** : `onewire_out` (sortie bus 1-Wire, open-drain)
- **LED[8:0]** : Données de température lues
- **LED9-11** : Signaux `done` (init, write, read)
- **LED14** : `cycle_done`
- **LED15** : `error` (absence capteur)

---

## Compétences Mobilisées

### Conception Numérique
- Architecture modulaire et hiérarchique (Top-Down)
- Conception de FSM synchrones multi-états avec gestion d'erreurs
- Respect des contraintes temporelles critiques (µs-level timing)
- Combinaison de signaux open-drain pour bus partagé

### Protocole & Communication
- Implémentation complète du protocole 1-Wire (Dallas/Maxim)
- Gestion du presence pulse, des time slots de lecture/écriture
- Séquençage de commandes ROM (Skip ROM, Convert T, Read Scratchpad)

### Robustesse & Fiabilité
- Anti-métastabilité par double bascule de resynchronisation
- Reset synchrone avec activation asynchrone
- Gestion d'erreurs avec timeout et état de récupération
- Validation exhaustive par 11 testbenches dont un émulateur complet

### Outils
- **Xilinx Vivado** : Synthèse, implémentation, génération de bitstream
- **VHDL** : Modélisation comportementale et structurelle
- **Simulation** : Waveforms Vivado, testbenches auto-vérifiants

---

## Arborescence du Projet

```
Projet/
├── Top.vhd                    # Module top-level (340 lignes)
├── Master_protocol.vhd        # FSM maître orchestrateur
├── Init.vhd                   # Initialisation 1-Wire
├── Write                      # Écriture bit 1-Wire
├── Write_control              # Sérialisation octet
├── Top_Write.vhd              # Wrapper écriture octet
├── Read_cmpl                  # Lecture 9 bits
├── Read_control.vhd           # Contrôleur lecture octet
├── Top_Read.vhd               # Wrapper lecture octet
├── Gestion_Affichage.vhd      # Affichage 7-segments BCD
├── time_generation.vhd        # Bases de temps
├── Reset_gen.vhd              # Générateur de reset
├── Resynchro.vhd              # Resynchronisation
├── tristate_buffer.vhd        # Buffer open-drain
├── nexys_a7_adc_100T.xdc      # Contraintes matérielles
├── testbench/
│   ├── tb_Init.vhd
│   ├── tb_Write.vhd
│   ├── tb_Top_Write.vhd
│   ├── tb_Top_Read.vhd
│   ├── tb_Master_protocol.vhd
│   ├── tb_TOP.vhd
│   ├── tb_TOP_EMU.vhd         # Émulateur DS18S20
│   ├── tb_Reset_gen.vhd
│   ├── tb_resynchro.vhd
│   ├── tb_time_generation.vhd
│   └── tb_tristate_buffer.vhd
└── README.md                  # Ce fichier
```
