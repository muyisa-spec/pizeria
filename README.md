# Pizza Manager

Application Flutter hors ligne de gestion de pizzeria. Les donnees sont stockees
localement avec SQLite, en CDF entiers, afin que les commandes restent utilisables
sans connexion.

## Fonctions incluses

- Tableau de bord des commandes et du chiffre d'affaires du jour.
- Gestion CRUD des categories et produits, avec disponibilite et recherche.
- Tailles de pizzas, supplements, panier partage entre les ecrans et calcul des totaux.
- Creation transactionnelle de commandes sur place, a emporter et en livraison.
- Suivi des statuts, historique conserve et encaissements partiels.
- Statistiques journalieres, hebdomadaires, mensuelles et repartition par type.
- Donnees de demonstration: 6 categories, 15 produits, 4 tailles et 8 supplements.

## Lancer le projet

```bash
flutter pub get
flutter run
```

Pour les verifications:

```bash
flutter analyze
flutter test
```

Si le projet ne possede pas encore les dossiers de plateformes dans votre SDK,
generez-les une fois avec `flutter create .` avant `flutter run`.
