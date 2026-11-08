# WeeklyStats : interface de lecture des chiffres d'une semaine

Pour l'accueil (D2), le bilan (E1, E2, E7, E9, E10, E14) et les alertes. Une seule source : la semaine en cours se calcule en direct, les semaines passées se lisent dans `household_weeks`. Les deux exposent les mêmes noms de champs.

## 1. Semaine en cours : `WeeklyStats`

```ruby
stats = WeeklyStats.new(household)                      # semaine en cours, fuseau du foyer
stats = WeeklyStats.new(household, household.week_containing(date))
```

Entrées : un `Household` et un `Week` (`app/models/week.rb`). Les enregistrements lus sont les `chore_logs` du foyer (`household_id`) dont `completed_at` tombe dans `week.range` (lundi 00:00 à dimanche 23:59:59, heure du foyer). Rien n'est écrit.

### Sortie globale

| Méthode | Type | Sens |
|---|---|---|
| `week` | `Week` | La semaine (`label` = "Semaine 41", `date_range`, `number`). |
| `outcome` | `:balanced` / `:unbalanced` / `:neutral` | Issue de la semaine. |
| `neutral_reason` | `nil` ou `:solo` `:arrival` `:paused` `:no_mental` `:no_execution` | Renseignée seulement si `outcome == :neutral`. |
| `fair_share` | Integer ou nil | `(100 / membres actifs).round` (50 à deux, 33 à trois, 25 à quatre). nil s'il n'y a aucun membre actif. |
| `zone` | `Range` ou nil | `(fair_share - 10)..(fair_share + 10)` : 40..60 à deux, 23..43 à trois, 15..35 à quatre. |
| `totals` | Hash | `{ mental:, execution:, logs:, minutes: }` sur les membres actifs. |
| `members` | Array de `MemberStats` | Tous les membres présents, actifs ou non, par ordre d'arrivée. |
| `active_members` / `paused_members` | Array | Sous-ensembles de `members`. |
| `to_h` | Hash | Tout ce qui précède, pour du JSON. |

### `MemberStats` (un par membre)

| Champ | Type | Sens |
|---|---|---|
| `member_id` | Integer | `household_members.id`. |
| `user_id` | Integer | |
| `first_name` | String | |
| `color`, `monogram` | String | Identité visuelle (palette de `HouseholdMember::COLORS`). |
| `active` | Boolean | Membre actif : pas en pause cette semaine. Seuls les actifs entrent dans les parts. |
| `paused` | Boolean | Une pause couvre au moins 4 jours de la semaine. |
| `arrival` | Boolean | Le membre est arrivé après le lundi 00:00. |
| `mental_count` | Integer | Enregistrements avec `mental_load`. |
| `execution_count` | Integer | Enregistrements avec `execution_load`. |
| `logs_count` | Integer | Enregistrements distincts (un enregistrement qui porte les deux charges compte une fois). |
| `minutes` | Integer | Somme de `time_spent`. Affiché, jamais compté dans l'issue. |
| `mental_share`, `execution_share` | Integer (%) ou nil | Part du membre dans le total de la charge, arrondie. nil quand le total de cette charge est 0 ou que le membre n'est pas actif. |
| `mental_in_zone`, `execution_in_zone` | Boolean ou nil | Part dans `zone`. nil quand la part est nil. |
| `in_zone` | Boolean ou nil | Les deux à la fois. |

Les pourcentages sont des entiers ; ils peuvent sommer à 99 ou 101. Les comptes bruts permettent d'écrire « 17 tâches sur 24 » : `mental_count` sur `totals[:mental]`.

### Règles de l'issue (ordre de priorité des raisons neutres)

1. `:solo` : moins de 2 membres présents.
2. `:arrival` : au moins un membre est arrivé après le lundi 00:00 de la semaine.
3. `:paused` : moins de 2 membres actifs (les autres sont en pause).
4. `:no_mental` : aucun enregistrement avec charge mentale.
5. `:no_execution` : aucun enregistrement avec charge d'exécution.

Sinon : `:balanced` si chaque membre actif est `in_zone` (mentale ET exécution), `:unbalanced` dans les autres cas. Une semaine déséquilibrée ne fait jamais reculer.

## 2. Semaines passées : `HouseholdWeek`

```ruby
household.household_weeks.final.order(:week_start)
week = household.household_weeks.find_by(week_start: monday)
```

| Champ | Sens |
|---|---|
| `week_start` | Date locale du lundi. |
| `status` | `provisional` (écrit le dimanche 20:00, mis à jour tant que la semaine n'est pas close) ou `final` (lundi 03:00, jamais réécrit). |
| `outcome`, `neutral_reason` | Mêmes valeurs que ci-dessus (chaînes). |
| `fair_share`, `members_count`, `logs_count`, `totals` | Instantané. |
| `pauses` | JSON : `[{ first_name:, starts_on:, ends_on: }]`, sans le motif (privé). |
| `computed_at`, `finalized_at` | |
| `amended_outcome`, `amended_reason`, `amended_at` | Amendement daté quand une pause déclarée après coup change l'issue d'une semaine déjà finale. L'instantané n'est pas touché. |
| `effective_outcome`, `effective_neutral_reason` | `amended_*` s'il existe, sinon l'original. À utiliser pour afficher et calculer. |
| `amended?` | Vrai s'il y a un amendement (afficher « révisé le … »). |
| `week` | Le `Week` correspondant. |
| `household_week_members` | Un `HouseholdWeekMember` par membre, avec les champs de `MemberStats` (prénom compris, `user_id` nullable pour l'anonymisation) et `amended_paused`. |

## 3. Niveaux, état et événements

Sur `Household` : `level` (0 à 5, 5 = ultime), `balanced_weeks_count`, `state` (`setting_up` `solo` `active` `warned` `blocked` `dormant`), `ultimate_window` (`{ ratio:, weeks:, balanced: }` sur les 52 dernières semaines finales hors neutres, sans « marge »). Sur `HouseholdMember` : `empty_weeks_streak`.

Historique : `household.level_changes` (`from_level`, `to_level`, `from_count`, `to_count`, `reason`, `week_start`, `occurred_at`). Événements pour les alertes du lot 8 : `household.events` (`kind`, `week_start`, `household_member_id`, `payload`, `occurred_at`, `notified_at` nul tant que rien n'est parti). Rien n'est envoyé par le moteur.
