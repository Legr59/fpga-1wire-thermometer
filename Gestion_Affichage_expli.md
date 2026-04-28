# Explication du module `Gestion_Affichage.vhd` (Thermomètre avec Dalle 7-Segments)

Ce module est chargé de prendre la donnée numérique brute issue du capteur de température (typiquement transmise sur 9 bits, signalant le signe et la valeur) et de la mettre en forme pour l'afficher lisiblement sur les 4 afficheurs 7 segments de la carte FPGA.

L'architecture se divise en trois grandes étapes fonctionnelles :

### 1. Traitement des données entrantes (Signe et Magnitude)
L'entrée `data_in` sur 9 bits correspond au format de température.
- Le bit de poids fort `data_in(8)` indique le signe (`is_negative`). 
- Si la température est négative (complément à 2), le module calcule sa valeur absolue (`mag_vec`) en inversant les bits et en ajoutant 1.
- Étant donné que la résolution du capteur est généralement de 0.5 °C pour un format 9 bits, le module multiplie la magnitude entière par 5. Cela revient à travailler avec **des dixièmes de degrés** (`temp_x10`). Par exemple, un `mag_vec` de `55` (qui correspondrait à 27.5 °C) devient `275`. Ce formattage décimal natif permet d'utiliser une simple virgule statique plus tard à l'affichage.

### 2. Conversion Binaire vers BCD (Double Dabble)
Pour contrôler les afficheurs 7 segments de manière décimale, la valeur entière (`temp_x10`) est d'abord transformée en un vecteur `bcd_input_vec` de 32 bits, puis convertie en digits grâce à l'algorithme "Shift and Add 3" dit *Double Dabble*.
Ce processus décale successivement les bits sur la gauche. Si un "bloc" de 4 bits atteint ou dépasse 5, on lui ajoute 3 avant le prochain décalage. En bout de ligne (après 32 cycles régentés par la machine à état `IDLE`, `LOAD`, `SHIFT`, `DONE_ST`), la partie haute du registre contient les dizaines, unités, et décimales séparées dans des groupes de 4 bits isolables de `0` à `9`.

### 3. Multiplexage de l'Affichage et Formatage
Un FPGA ne peut allumer qu'un seul afficheur physiquement à un instant T (les segments A-G de tous les afficheurs sont câblés ensembles, seules les Anodes permettent de sélectionner le chiffre). Le module crée une illusion d'optique via un balayage rapide (Multiplexage) :
- Un compteur `counter_refresh` génère une fréquence de balayage d'environ 1 kHz (tous les 100 000 coups de l'horloge système de 100 MHz).
- `anode_select` (0 à 3) choisit successivement un des 4 afficheurs de droite.

**Attribution par chiffre :**
- **Afficheur 0 (Droite) :** Affiche la **décimale** (le dernier digit BCD de `temp_x10`).
- **Afficheur 1 :** Affiche les **unités** de la température. À cette position, le Point Décimal (`dp_out`) est allumé en permanence pour scinder le chiffre (ex: 27**.**5).
- **Afficheur 2 :** Affiche les **dizaines**. Il est couplé à un test d'effacement ("Zero Blanking"). S'il fait moins de 10°C, cet afficheur reste éteint au lieu d'afficher "09.5", ce qui offre une meilleure clarté.
- **Afficheur 3 (Gauche) :** Affiche soit un **signe négatif** (`-` géré par le code spécial `1010`) s'il gèle, soit les **centaines** dans le cas extrême où la température atteindrait plus de 100°C. Si aucun de ces cas n'est réuni, ce digit est éteint.

Le `case` final traduit finalement les valeurs de `0` à `9` (ainsi que notre code `1010` pour le signe "Moins") en allumant précisément les barres lumineuses (A, B, C, D, E, F, G) de l'anode ciblée.
