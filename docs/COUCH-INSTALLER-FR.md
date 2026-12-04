# Installation Steam Deck — Public Preview v1.5

Ce projet expérimental dérive de [MKDSrust](https://github.com/CameronStorer/MKDSrust) de Cameron Storer. Il nécessite votre propre ROM Mario Kart DS USA/Australia AMCE révision 0, non modifiée. Aucun jeu compilé ni ROM n'est fourni.

1. Passez en mode Bureau sur le Steam Deck.
2. Téléchargez l'archive complète de l'installateur dans les [Releases](https://github.com/vbinot100/MKDSrust-Couch/releases), puis extrayez-la dans votre dossier personnel.
3. Ouvrez le dossier extrait. Lancez `Install-MKDSrust-Couch.sh`, ou ouvrez Konsole dans ce dossier et tapez `bash Install-MKDSrust-Couch.sh`.
4. Sélectionnez votre ROM, puis le format de votre écran (16:10 pour le Deck, 16:9 pour une TV).
5. Confirmez la compilation locale. Internet et plusieurs Go de stockage sont nécessaires (20 Go libres conseillés par prudence). Gardez le Deck éveillé et branché.
6. L'ajout à Steam est facultatif. Enregistrez et fermez vos autres jeux avant d'accepter. Sinon, ajoutez manuellement `~/.local/share/MKDSrust-Couch/play-couch.sh` en tant que jeu non-Steam. Ne forcez pas Proton.
7. Revenez en Gaming Mode et lancez MKDSrust-Couch.

La compilation et le lancement ont été validés par le mainteneur sur son Steam Deck via la procédure en ligne de commande. L'installation entièrement graphique et sur un appareil vierge reste à valider. Les fonctions multijoueurs, notamment la synchronisation à quatre et la visibilité étendue, restent expérimentales. Une première connexion invitée peut nécessiter un apprentissage manuel.

Pour le dépannage, les commandes avancées et les précautions concernant les mises à jour, voir le [guide anglais](COUCH-INSTALLER.md). Le dossier de jeu existant n'est pas écrasé par une nouvelle installation. Les ROMs, sauvegardes, fichiers générés et journaux privés ne doivent pas être publiés.

[Crédits et licences](COUCH-CREDITS.md) · [Contrôles et multijoueur](COUCH.md) · [Tests restants](COUCH-TESTING.md)
