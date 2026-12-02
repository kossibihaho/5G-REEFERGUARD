# PARTIE 5 : Cas d'usage eMBB : transmission vidéo

## 1. Objectif

Mettre en place un scénario de vidéosurveillance simulée du terminal frigorifique afin d'évaluer le comportement de flux vidéo sur le réseau 5G privé.

Les flux représentent la surveillance des zones de stockage, des opérations de manutention, de la circulation des véhicules et des interventions autour des conteneurs.

## 2. Travaux à réaliser

### 2.1. Préparation du scénario
- Définir les zones représentées par les flux vidéo.
- Sélectionner des vidéos de test adaptées.
- Définir les profils de transmission.
- Documenter les paramètres utilisés.

### 2.2. Génération des flux vidéo
- Utiliser FFmpeg pour générer ou transmettre les flux.
- Définir plusieurs profils reproductibles.
- Documenter la résolution, le débit cible et l'encodage.
- Préparer plusieurs configurations.
- Vérifier la continuité de la transmission.

Les essais devront notamment permettre de tester 1, 2 et 4 flux, ou davantage selon les ressources disponibles.

### 2.3. Transmission sur le réseau 5G
- Définir le chemin de transmission des flux.
- Vérifier la connectivité avec le réseau simulé.
- Collaborer avec le membre 3 pour l'accès au réseau.
- Documenter les paramètres réseau.
- Définir le récepteur vidéo et le faire passer par l'interface de l'UE avec la partie 3.
- Définir la méthode de mesure des pertes (iPerf3 UDP en complément de FFmpeg).
- Vérifier la coexistence avec le trafic MIoT.

### 2.4. Mesures eMBB
- Mesurer le débit utilisé par les flux.
- Observer les pertes de paquets avec la méthode définie en 2.3.
- Observer les interruptions.
- Comparer les résultats selon le nombre de flux.
- Observer l'effet de la coexistence avec le trafic MIoT.

### 2.5. Scénarios de test
Préparer au minimum :

- Un scénario avec un flux vidéo.
- Un scénario avec deux flux vidéo.
- Un scénario avec quatre flux vidéo ou davantage si possible.
- Un scénario combinant flux vidéo et trafic MIoT.

## 3. Contraintes techniques

- Utiliser FFmpeg.
- Utiliser des vidéos de test.
- Documenter les profils et débits configurés.
- Distinguer les limites de la machine virtuelle des limites du réseau simulé.
- Éviter de saturer les ressources au point de rendre les mesures inexploitables.
- Ne pas attribuer automatiquement les performances observées à une amélioration du réseau 5G.

## 4. Livrables attendus

- Scripts de génération ou de transmission vidéo.
- Configuration des flux.
- Profils vidéo documentés.
- Scénarios de tests eMBB.
- Mesures de débit et de pertes.
- Résultats des tests de coexistence MIoT/eMBB.
- Description du récepteur vidéo et de la méthode de mesure des pertes.

## 5. Critères de validation

- Les flux vidéo sont générés et transmis correctement.
- Plusieurs configurations peuvent être testées.
- Les paramètres de chaque essai sont documentés.
- Les mesures peuvent être répétées.
- Les résultats sont exploitables pour l'analyse QoS.
