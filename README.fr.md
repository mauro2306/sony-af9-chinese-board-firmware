# Sony KD-65AF9 : sauver le téléviseur avec une carte mère chinoise KD-65A9F

*[English version](README.md)*

Voici comment une **Sony KD-65AF9** européenne (BRAVIA OLED de 2018, Android TV 10) a été remise en marche avec une **carte mère KD-65A9F de Chine continentale**. Elle tourne maintenant sur un firmware officiel Sony, avec le Play Store et sans interface chinoise.

- Pas de root, pas de déverrouillage du bootloader, pas de programmateur eMMC, pas de firmware modifié.
- Uniquement des paquets OTA signés par Sony, installés par le propre outil de mise à jour de Sony, déclenché via ADB réseau.
- Elle a été testée uniquement sur le modèle **65"** (KD-65AF9 avec une carte KD-65A9F).
- Elle **devrait aussi fonctionner sur les 55" KD-55AF9 / KD-55A9F** : c'est la même famille OLED 2018, sur la même plateforme. Le paquet régional (`sony_atvotafull_2018_…_hka_auth.zip`) ne contient qu'un seul zip interne, que Sony utilise pour toute la gamme 2018 de la région, donc le 55" reçoit le même fichier. Ce n'est **pas testé** : vérifiez d'abord que votre carte indique aussi `DESTINATION_DTMB_CN` (`scripts/diag_readonly.sh`). Les retours sont bienvenus.
- La même logique s'applique probablement aux autres Sony Android TV « UR » de 2018 (ZF9, XF90…) vendues avec des cartes chinoises, mais ce n'est pas testé non plus.

## Contexte

- Beaucoup de cartes AF9 meurent de la **panne eMMC** bien connue : TV bloquée sur le logo, redémarrages en boucle, eMMC corrompue. La carte européenne porte la référence **1-983-356-11**.
- Les cartes de remplacement bon marché sont souvent des **cartes chinoises KD-65A9F (1-983-356-21)**. Elles se montent et pilotent la dalle, mais avec le firmware chinois : interface chinoise, pas de Google Play, applications chinoises.
- Les modèles chinois et européen partagent le même identifiant de modèle Sony (`0FA70A0BA0AB`). Les paquets signés Sony des autres régions s'installent donc sur la carte chinoise.

## En bref : quel firmware ?

| Firmware sur la carte chinoise | Résultat |
|---|---|
| Chinois (d'origine) | Fonctionne, mais interface chinoise et pas de Google Play |
| **Europe v6.6230** | S'installe et démarre (Play Store OK), **mais** : le port Ethernet n'obtient jamais de liaison, le Wi-Fi coupe toutes les 3 min environ, et **après une mise en veille l'écran affiche des lignes horizontales colorées ou reste noir** (le logo Sony est normal, l'interface s'entend toujours derrière) |
| **Hong Kong v6.6230 (recommandé)** | Fonctionne jusqu'ici : Play Store, liaison Ethernet, image normale après la veille. Observé sur une courte période seulement, sur une seule TV. Vous choisissez votre langue et votre pays pendant la configuration. |

Voici l'écran avec le **firmware européen**, après une mise en veille (le motif change selon le menu affiché derrière) :

<p>
<img src="images/eu_firmware_lines_after_standby_1.jpg" width="49%" alt="Firmware européen sur la carte chinoise : lignes horizontales colorées après la veille">
<img src="images/eu_firmware_lines_after_standby_2.jpg" width="49%" alt="Firmware européen sur la carte chinoise : lignes horizontales vertes et blanches après la veille">
</p>

Avec le **firmware HK**, l'image est normale jusqu'à présent (courte période d'observation).

**Explication possible (une hypothèse, pas une certitude) :** la carte garde sa **destination** dans sa propre mémoire : `DESTINATION_DTMB_CN`, région CN (clé ModelVariation 39), et une mise à jour du firmware ne la modifie pas (ce point a été vérifié). Je suppose que le firmware européen, avec une destination chinoise, configure mal une partie du matériel, ce qui pourrait expliquer les problèmes d'Ethernet et d'affichage. Hong Kong utilise la même norme TV que la Chine (DTMB), le firmware HK correspond peut-être simplement mieux à cette destination. La cause exacte n'est pas identifiée, et un problème matériel ou de timing n'est pas exclu.

## Anti-retour et dates de compilation (important)

- **Protection anti-retour** (AVB) : la TV refuse un paquet dont le numéro est *inférieur* à celui installé. Ce numéro figure dans le nom du zip interne, par exemple `..._16062301000725.zip`. Changer de région avec le **même** numéro fonctionne (Europe v6.6230 → HK v6.6230).
- **Date de compilation :** la version HK v6.6230 a été compilée **94 secondes avant** la version européenne v6.6230. `update_engine` a écrit dans son journal `The current OS build timestamp (…) is newer than the maximum timestamp in the manifest (…)`, mais **il n'a pas bloqué l'installation**. Sur ce firmware Sony, ce contrôle n'est qu'un avertissement, et le passage Europe → HK a fonctionné.
- On **ne peut pas** revenir à un numéro de paquet plus ancien, par exemple un ancien firmware chinois ou HK.

## Ce qu'il faut

- La TV avec la carte chinoise, connectée au réseau.
- Un PC avec `adb` (Android platform-tools).
- Une clé USB en FAT32 ou exFAT, avec environ 2 Go libres.
- Le paquet **Hong Kong v6.6230** de Sony : `sony_atvotafull_2018_1606230100_hka_auth.zip` (1 476 059 951 octets). Il se trouve sur la page d'assistance Sony Hong Kong (« Firmware update to v6.6230 for Hong Kong », sony-asia.com / sony.com.hk, document 00302385). Ces pages peuvent refuser les visiteurs hors d'Asie.
- Pour référence, le paquet européen est `https://tv.update.me.sony.com/OND/2018/eu/main/PS215296/sony_atvotafull_2018_1606230100_eua_auth.zip`. Il est **déconseillé** sur la carte chinoise, pour les raisons ci-dessus.

Paquets utilisés (SHA-256 du zip **interne**) :

| Région | Zip interne | SHA-256 |
|---|---|---|
| HK v6.6230 | `sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip` | `35b084c91700e949127fbaff8f779947fd4425ad047b17f3b8e4ff452c125099` |
| Europe v6.6230 | `sony_dtv0FA70A0BA0AB_00004100_16062301000725.zip` | `fde510726d427de2064188f60bc0b696b073a707e5d18460d242778fe77c0890` |

## Procédure

### 1. Activer ADB sur la TV

Paramètres → Préférences de l'appareil → À propos → cliquer 7 fois sur **Build**. Ensuite, dans les Options pour les développeurs, activer le **débogage USB** et le **débogage ADB réseau**. Noter l'adresse IP de la TV (Paramètres → Réseau).

### 2. Préparer la clé USB (sur le PC)

```bash
unzip sony_atvotafull_2018_1606230100_hka_auth.zip   # donne le zip interne sony_dtv..._16062301000725.zip
sha256sum sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip
mkdir -p /media/<cle>/HK_FW && cp sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip /media/<cle>/HK_FW/
```

Copiez le zip **interne**, pas le `_auth.zip` extérieur. Éjectez proprement la clé et branchez-la sur la TV.

> Le zip **doit être sur une clé USB**. Si vous le copiez dans la mémoire interne de la TV, SELinux empêche `update_engine` de le lire, et la TV affiche l'**erreur 1002** (rien n'est écrit).

### 3. Lancer la mise à jour

```bash
adb connect <IP_TV>:5555            # accepter la demande sur la TV
adb -s <IP_TV>:5555 shell ls /storage   # la clé est l'entrée autre que emulated/self/sdcard*, ex. 1234-ABCD

chmod +x scripts/*.sh
export DEV=<IP_TV>:5555
export REMOTE_ZIP=/storage/<VOLUME_USB>/HK_FW/sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip
export ZIP_SHA256=35b084c91700e949127fbaff8f779947fd4425ad047b17f3b8e4ff452c125099

./scripts/sony_usb_ota_via_adb.sh prepare   # vérifie le zip depuis la TV, autorise la lecture USB
./scripts/sony_usb_ota_via_adb.sh start     # lance l'outil de mise à jour Sony (environ 5 minutes)
./scripts/sony_usb_ota_via_adb.sh status    # répéter jusqu'à onPayloadApplicationComplete(errorCode=0)
./scripts/sony_usb_ota_via_adb.sh restore   # annule les changements temporaires
```

L'étape `start` se résume à une seule commande, que vous pouvez aussi taper à la main :

```bash
adb shell am start-foreground-service --user 0 \
  -n com.sony.dtv.systemupdate/com.sony.dtv.systemupdate.service.NddManualAgentService \
  -a com.sony.dtv.intent.action.START_UPDATE \
  --es com.sony.dtv.intent.extra.URL "file:///storage/<VOLUME_USB>/HK_FW/<zip interne>" \
  --ei com.sony.dtv.intent.extra.SEAECH_TYPE 0
```

(`SEAECH_TYPE` est l'orthographe de Sony.) La TV peut aussi afficher « Mise à jour prête à être installée à l'arrêt du téléviseur ».

La mise à jour s'écrit sur la **partition inactive** (A/B). Le système en cours n'est pas touché, et la signature Sony est vérifiée avant toute écriture. Si la nouvelle partition ne démarre pas, la TV revient sur l'ancienne.

### 4. Basculer sur le nouveau firmware

Éteignez la TV avec la télécommande. Elle redémarre sur la nouvelle partition, ce qui prend quelques minutes. Vérifiez ensuite avec `adb shell getprop ro.build.fingerprint` :

```
Sony/BRAVIA_UR1_4K_HK/BRAVIA_UR1_4K:10/QTG3.200305.006.S97/662301:user/release-keys
```

### 5. Réinitialisation d'usine

Faites une réinitialisation d'usine (Paramètres → Préférences de l'appareil → Réinitialiser), puis configurez la TV avec votre langue et votre pays. ADB est de nouveau désactivé après la réinitialisation.

## Remarque sur le Wi-Fi

La puce Wi-Fi (MediaTek MT7668) suit la région **CN** de la carte. On ne peut pas la changer sans root. Avec le firmware européen, le Wi-Fi coupait toutes les 3 minutes environ sur un **canal 5 GHz DFS** (52 à 144) ; la région CN est la cause probable, mais ce n'est pas prouvé. Solutions possibles :

- utiliser l'**Ethernet** : il fonctionne jusqu'ici avec le firmware HK ; supprimez le réseau Wi-Fi enregistré pour que la TV reste toujours sur le câble ;
- ou régler le 5 GHz de la box sur les canaux **36 à 48**, ou passer en 2,4 GHz.

Le noyau contient aussi les pilotes d'adaptateurs Ethernet USB (Realtek RTL8153 `r8152`, ASIX AX88179).

## Diagnostic en lecture seule

`scripts/diag_readonly.sh <IP_TV>` relève la version, les partitions, l'état Ethernet et la destination/région de la carte **sans rien modifier**.

## Crédits et avertissement

- La méthode via le service de mise à jour vient du forum Chiphell (fil 2915377), adaptée à la plateforme UR de 2018.
- Discussions sur la panne eMMC de ces cartes : elektroda.com.
- Ça a fonctionné sur une TV. Vous le faites à vos risques. Seuls des paquets officiels signés par Sony sont utilisés, et la TV les vérifie avant d'écrire.
