# Explication du module `Master_protocol.vhd`

Le module `Master_protocol` agit comme l'orchestrateur principal (Machine à États Finis - FSM) pour la communication avec le capteur de température au format 1-Wire.

Il gère la séquence requise par le protocole 1-Wire pour interroger le capteur :
1. **Initialisation (Reset / Presence)** : Envoi d'une impulsion de reset et attente de la réponse de présence du capteur.
2. **Identification** : Envoi de la commande `0xCC` (Skip ROM) pour s'adresser au seul capteur présent sur le bus.
3. **Commande de Conversion** : Envoi de la commande `0x44` (Convert T) pour déclencher la mesure de température.
4. **Attente** : Le capteur 1-Wire pouvant prendre du temps pour cette conversion (jusqu'à 750 ms), la machine à états inclut un délai d'attente d'au moins 800 millisecondes (`WAIT_CONV`).
5. **Nouvelle Initialisation** : Re-synchronisation obligatoire du bus avant de transmettre de nouvelles instructions.
6. **Demande de Lecture** : Envoi de `0xCC` (Skip ROM) puis `0xBE` (Read Scratchpad) pour demander au capteur d'envoyer sa mémoire interne (dont font partie les octets de température).
7. **Lecture effective** : Déclenchement du module de lecture subalterne (`Top_Read` ou `Read_cmpl`) pour la réception des données.

### Détails des États (State Machine)
- `IDLE` : Attente du signal de démarrage de cycle (`cycle_start`).
- `INIT` : Pilote le signal de `start_init` et attend la confirmation. Traite le cas d'erreur.
- `WRITE` : Pilote les envois d'octets de commande (tirés d'une ROM interne), et navigue dans les différentes étapes du protocole.
- `WAIT_CONV` : Implémente le délai bloquant de 800ms à l'aide du signal `clken_1ms`.
- `READ` : Déclenche et attend la fin de la lecture asynchrone.
- `ERROR` : État terminal de blocage en cas de défaut matériel / d'absence du capteur.

Ce module garantit que les opérations élémentaires d'écriture, de lecture et d'initialisation se succèdent dans le respect strict des temporisations macroscopiques du capteur DS18B20 par exemple.
