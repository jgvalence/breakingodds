# Broken Odds - Relic and Dice Ideas

Sources d'inspiration lues pour ce document:
- Clover Pit Charms: https://cloverpit.fandom.com/wiki/Charms
- Balatro Jokers (FR): https://balatro.fandom.com/fr/wiki/Jokers

Notes:
- ce document prend des idees de structure, de familles d'effets, et de densite de contenu depuis Clover Pit et Balatro
- il ne reprend pas les couts, car l'economie de Broken Odds n'est pas encore fixee
- les noms ci-dessous sont des noms de travail
- certaines idees sont compatibles avec le runtime actuel, d'autres demandent encore du support de feuille, de retrigger, ou de regles de "contains"

## Ce que Clover Pit apporte comme bonnes idees

Patterns utiles a reprendre:
- effets en familles qui montent en puissance avec la rarete
- effets de seuil: "si 3+ choses arrivent", "si tu rates 2 fois", "si tu banques tot"
- effets de secours ou de pity pour eviter les runs trop seches
- effets one-shot ou qui s'usent avec le temps
- effets qui ne donnent pas seulement du score, mais ouvrent du controle, de l'economie, ou de la fiabilite
- effets qui manipulent le magasin, le pool, ou les probabilites plutot que le resultat final brut
- effets de debut de round, fin de round, premier lancer, dernier lancer
- effets qui ciblent une sous-famille precise pour pousser un vrai build

Pour Broken Odds, les transpositions les plus fortes sont:
- categories specialisees
- interactions avec le sac et la reserve
- mutation permanente des faces
- recompense d'efficacite si on clear tot
- effets de secours en cas de round rate

## Ce que Balatro apporte comme bonnes idees

Patterns utiles a reprendre:
- une grosse partie des effets peuvent etre etroits mais memorables, pas seulement generiques
- il faut des bonus additifs et multiplicatifs, sinon tous les objets se ressemblent
- un excellent item peut recompenser une sous-famille tres precise: pair, straight, suit, rang, parite, etc.
- les meilleurs objets ne donnent pas juste des chiffres: ils changent la facon de jouer le round ou de construire le pool
- les effets de retrigger ou de repetition sont tres forts pour la sensation de combo
- les effets permanents sur les pieces du build elles-memes sont plus excitants que les simples buffs passifs
- l'economie et les slots sont aussi des axes de build, pas juste le score
- un grand pool d'objets fonctionne mieux quand il est organise en familles lisibles et non comme une liste plate

Transpositions fortes pour Broken Odds:
- suit / rang / couleur dans Balatro -> categorie / parite / valeur / statut mutate / actif / reserve dans Broken Odds
- deck size dans Balatro -> taille du sac, taille de la reserve, quantite de des standards restants
- discard / hand economy -> rerolls, banking, categories inutilisees, categories brulees
- retrigger de carte -> retrigger de de, repetition d'un bonus de categorie, ou re-resolution d'un effet de de
- editions de joker -> variantes plus tard de reliques ou des: gilded, cursed, polished, negative

## Vocabulaire de triggers a standardiser

Triggers tres utiles a garder en tete pour la suite:
- au debut du round
- avant le premier lancer
- apres le premier lancer
- apres chaque reroll
- au moment ou une categorie score
- si une categorie score 0
- si le roll contient deja une sous-structure utile
- quand tu banques avec X categories inutilisees
- a la fin du round si le round est clear
- si le round est perdu
- quand un de entre depuis la reserve
- quand un de reste garde entre deux lancers
- quand une face est mutee
- par taille du sac ou de la reserve
- par nombre de fois qu'une categorie a deja ete utilisee dans la run

Note de design:
- Balatro montre qu'un mot cle du type "contains" ouvre enormement de design.
- Pour Broken Odds, cela peut vouloir dire: un cinq identiques contient un 4 of a Kind, un 4 of a Kind contient un 3 of a Kind, un Full House contient un pair et un 3 of a Kind, une Sequence of 5 contient 5 valeurs uniques.
- Ce n'est pas obligatoire pour le MVP, mais c'est un excellent multiplicateur de design pour plus tard.

## Grille de rarete proposee

- Common: effet simple, lisible, un seul axe, peu ou pas de nouvelle UI.
- Uncommon: effet conditionnel ou combo simple, commence a toucher le sac, la reserve, ou les mutations.
- Rare: effet de build, de tempo fort, ou de manipulation de feuille/sac.
- Legendary: effet qui change la facon de jouer une run, sauvetage, duplication, reecriture de regles, ou grosse acceleration.

## Cible de contenu recommandee pour v1.0

Reponse courte:
- oui, viser environ 100 reliques et 50 des differents pour une vraie v1.0 est une bonne ambition pour Broken Odds
- non, il ne faut pas essayer de les inventer comme 150 objets totalement isoles
- il faut les construire par familles d'effets, comme Balatro le fait tres bien

Recommandation de volume:
- prototype solide: 35 a 45 reliques, 18 a 25 des
- early access / grosse demo: 60 a 75 reliques, 30 a 40 des
- v1.0 confortable: 80 a 100 reliques, 40 a 50 des
- v1.0 tres ambitieuse: 100 a 120 reliques, 50 a 60 des

En dessous d'environ 60 reliques et 30 des, le risque est que les runs commencent a trop se repeter si les events, curses et variantes de shop restent encore modestes.

## Plan de families pour atteindre 100 reliques / 50 des

### Families de reliques

| Famille | Cible v1.0 |
| --- | --- |
| specialisation de categories | 12 |
| interaction sac / reserve | 12 |
| efficacite / banking | 10 |
| mutation de faces / croissance | 10 |
| economie / shop / thinning | 8 |
| rescue / pity / anti-brick | 8 |
| manipulation de feuille | 12 |
| tempo de reroll / rythme de round | 8 |
| risque / maudit / upside dangereux | 8 |
| legendaries run-warping | 8 |
| Total cible | 96 |

### Families de des

| Famille | Cible v1.0 |
| --- | --- |
| des specialises par categorie | 10 |
| des d'entree depuis la reserve | 6 |
| des qu'on veut garder | 6 |
| des de shape de valeurs (high/low/odd/even/polarized) | 8 |
| des reactifs aux mutations | 6 |
| des economie / tempo | 4 |
| des control / retrigger / utility | 6 |
| des maudits / high risk | 6 |
| Total cible | 52 |

## Relic ideas

### A. Specialisation de categories

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| loaded_ledger | Loaded Ledger | Rare | La prochaine categorie scoree apres une interaction reserve gagne un bonus plat. |
| straight_razor | Straight Razor | Common | Sequence of 5 gagne un bonus fixe. Si les 5 valeurs sont toutes differentes des le premier lancer, bonus double. |
| house_portrait | House Portrait | Common | Full House donne un petit bonus d'or en plus du score. |
| jackpot_annex | Jackpot Annex | Uncommon | Cinq identiques gagne un bonus multiplicatif si au moins 1 de du round vient de la reserve. |
| chance_funnel | Chance Funnel | Common | Chance gagne +1 score par valeur totale au-dessus de 20. |
| trio_charter | Trio Charter | Common | 3 of a Kind gagne un bonus fixe. Si le roll contient deja un 4 of a Kind, bonus augmente. |
| quartet_stamp | Quartet Stamp | Uncommon | 4 of a Kind gagne un bonus plus fort, mais Chance perd un peu de valeur. |
| full_house_registry | Full House Registry | Rare | La premiere fois de chaque round que tu scores Full House, gagne aussi un petit effet de banking. |

### B. Sac / reserve / swaps

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| reserve_mirror | Backroom Mirror | Uncommon | Une fois par round, echange 1 de actif avec 1 de de la reserve. Le de entrant est relance immediatement. |
| backstage_key | Backstage Key | Rare | Au debut du round, regarde la reserve et fais 1 swap avant le premier lancer. |
| dealer_glove | Dealer's Glove | Rare | Une fois par round, apres le premier lancer, tu peux redraw 1 de actif depuis la reserve. |
| hidden_shoe | Hidden Shoe | Common | Le premier swap de la reserve chaque round coute 0 ressource secondaire plus tard, ou donne un petit bonus plat pour le prototype. |
| stage_trapdoor | Stage Trapdoor | Uncommon | Quand tu banques avec 2+ categories inutilisees, tu peux remettre 1 de actif dans la reserve et en tirer 1 autre au round suivant. |
| reserve_scope | Reserve Scope | Uncommon | Affiche 1 de supplementaire de la reserve et donne un petit bonus si tu joues sans le toucher. |
| pocket_dealer | Pocket Dealer | Common | Le premier de entrant depuis la reserve gagne +1 a sa valeur finale ce round. |
| velvet_turnstile | Velvet Turnstile | Rare | Une fois par round, un swap actif <-> reserve peut garder la meilleure valeur des deux des. |

### C. Efficacite / banking

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| velvet_stamp | Velvet Stamp | Uncommon | La premiere fois de chaque round que tu banques avec 2+ categories inutilisees, ajoute +1 a une face aleatoire d'un de en reserve. Effet permanent pour la run. |
| dead_heat_clause | Dead Heat Clause | Rare | Si tu reaches la cible sur ta derniere categorie disponible, gagne quand meme un petit bonus d'efficacite. |
| neat_ledger | Neat Ledger | Common | Si tu clear le round avec 3 categories ou moins, gagne un petit bonus d'or. |
| early_window | Early Window | Uncommon | Le premier round clear avec 2+ categories inutilisees dans chaque biome de progression donne une reward plus rare. |
| last_call_whistle | Last Call Whistle | Rare | Si tu banques immediatement des que la cible est atteinte, gagne un multiplicateur de reward. |
| banker_chime | Banker's Chime | Common | Chaque round clear avec au moins 1 categorie inutilisee donne un petit bonus plat au round suivant. |
| overkill_receipt | Overkill Receipt | Uncommon | Si tu continues apres avoir atteint la cible, gagne un petit bonus d'or par categorie supplementaire utilisee. |
| quiet_exit_pass | Quiet Exit Pass | Rare | Si tu banques sans utiliser Chance, gagne une mutation mineure sur un de standard. |

### D. Mutation de faces / croissance permanente

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| tarot_wire | Tarot Wire | Legendary | Chaque mutation de face appliquee pendant la run donne un bonus cumulatif global au score. Si tu completes un round sans mutation depuis le round precedent, le bonus baisse. |
| scaffold_press | Scaffold Press | Uncommon | La premiere mutation appliquee a chaque round gagne +1 intensite. |
| crooked_stamp | Crooked Stamp | Common | La premiere fois de chaque shop que tu achetes une mutation, son effet est legerement meilleur. |
| bench_grinder | Bench Grinder | Rare | Quand tu mutates un de, gagne aussi un petit bonus temporaire sur ce de pour le round suivant. |
| bone_archive | Bone Archive | Rare | La premiere fois que chaque de est mute dans la run, il donne aussi un petit bonus de categorie lie a sa meilleure face. |
| growth_spool | Growth Spool | Uncommon | Tous les 3 rounds clear, ameliore la plus basse face d'un de standard. |
| crooked_manual | Crooked Manual | Common | Les events de mutation offrent 1 choix supplementaire. |
| fossil_registry | Fossil Registry | Rare | Si un meme de a ete mute 3 fois, il gagne un tag de prestige donnant un bonus permanent. |

### E. Economie / shop / thinning

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| house_coupon | House Coupon | Common | Le premier outil de thinning ou de reroll de shop de chaque boutique est gratuit. |
| showroom_neon | Showroom Neon | Uncommon | La boutique affiche 1 offre de relique supplementaire. |
| pawn_ticket | Pawn Ticket | Common | Vendre ou purger un de standard donne un peu plus d'or que la normale. |
| gilded_rake | Gilded Rake | Uncommon | Le premier retrait de de du sac a chaque shop coute moins cher. |
| market_tally | Market Tally | Rare | Chaque fois que tu n'achetes pas de relique dans un shop, la prochaine relique gagne une rarete moyenne plus haute. |
| black_label_tab | Black Label Tab | Rare | La premiere relique achetee chaque round clear peut etre "foil-like" plus tard, ou donne un petit bonus additionnel pour le prototype. |
| cut_list | Cut List | Common | Si ton sac contient 5 des standards ou moins, gagne un petit bonus plat global. |
| reserved_credit | Reserved Credit | Rare | Si tu quittes le shop avec de l'or non depense, la prochaine purge coute moins cher et la prochaine relique score un petit bonus de qualite. |

### F. Rescue / pity / anti-brick

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| cold_table_insurance | Cold Table Insurance | Common | Si tu brules une categorie pour 0, ta tentative suivante gagne +1 reroll ce round. |
| last_call_bell | Last Call Bell | Legendary | Une fois par run, si un round devait etre perdu, restaure 1 categorie vide, fais un redraw depuis la reserve, puis continue le round. |
| busted_fuse | Busted Fuse | Uncommon | La premiere fois de chaque round qu'une categorie score 0, gagne un petit bonus defensif ou d'or. |
| second_wager | Second Wager | Rare | Une fois par round perdu, rembourse une partie de la perte sous forme de mutation ou d'or. |
| pity_lamp | Pity Lamp | Common | Si tu rates deux categories de suite, la suivante gagne un bonus fixe. |
| soft_landing | Soft Landing | Uncommon | Si tu perds un round a moins de 10% de la cible, gagne une petite relique temporaire au round suivant. |
| fail_safe_chip | Fail-Safe Chip | Rare | Une fois par round, un de affiche a 1 peut etre traite comme 2 minimum. |
| mercy_register | Mercy Register | Rare | Si tu termines un round avec toutes les categories utilisees, gagne une petite recompense quand meme. |

### G. Manipulation de feuille

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| split_contract | Split Contract | Rare | Au debut de chaque round, remplace Chance par une deuxieme copie de 3 of a Kind ou 4 of a Kind. |
| pit_boss_seal | Pit Boss Seal | Legendary | Au debut de chaque round, choisis 1 categorie: elle est dupliquee pour ce round, mais une autre categorie est verrouillee. |
| double_entry_book | Double Entry Book | Rare | La premiere categorie scoree dans le round est dupliquee en version plus faible. |
| crooked_index | Crooked Index | Uncommon | Une categorie aleatoire faible est remplacee par une categorie favorite de la run. |
| chance_rewrite | Chance Rewrite | Rare | Chance est remplacee par Wild Chance: meme score de base, bonus si au moins 1 de vaut 6. |
| house_swap_clause | House Swap Clause | Uncommon | Full House peut etre echange avec Sequence of 5 pour le round au debut du round. |
| triple_ledger | Triple Ledger | Legendary | Une fois par run, une categorie choisie existe en triple exemplaire pour un round entier. |
| blank_slot_deed | Blank Slot Deed | Rare | Retire une categorie de la feuille, mais augmente fortement les rewards d'efficacite si tu clear quand meme. |

### H. Tempo de reroll / rythme de round

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| patient_hand | Patient Hand | Common | Si tu scores sans utiliser tous tes rerolls, gagne un petit bonus plat. |
| green_lamp | Green Lamp | Common | Chaque round clear avec au moins 1 reroll non depense donne +1 petit bonus cumulatif pour la run. |
| fever_ticker | Fever Ticker | Uncommon | Chaque reroll consecutive sur le meme set de des gardes augmente legerement la prochaine categorie scoree. |
| loaded_pause | Loaded Pause | Rare | Si tu ne rerolls pas apres le premier lancer, la categorie choisie gagne un multiplicateur. |
| calm_counter | Calm Counter | Common | Le premier roll score sans reroll de chaque round gagne un bonus fixe. |
| last_spin_meter | Last Spin Meter | Uncommon | Utiliser ton dernier reroll donne un bonus plus fort que la moyenne. |
| no_face_streak | No Face Streak | Rare | Chaque categorie scoree sans utiliser de de a haute valeur visible donne un scaling progressif. |
| overclock_latch | Overclock Latch | Rare | Plus tu utilises de rerolls dans le round, plus la derniere categorie du round devient puissante. |

### I. Risque / maudit / upside dangereux

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| red_notice | Red Notice | Uncommon | Les categories gagnent un bonus plus fort si au moins un de actif montre 1. |
| black_velvet | Black Velvet | Rare | Gros bonus multiplicatif si tous les des actifs montrent 4+; malus leger sinon. |
| blood_marker | Blood Marker | Rare | Chaque fois qu'un score 0 arrive, gagne du scaling permanent, mais une face aleatoire d'un autre de peut empirer. |
| cursed_receipt | Cursed Receipt | Uncommon | La premiere relique achetee au shop coute moins cher mais ajoute un petit malus temporaire au round suivant. |
| collapse_clause | Collapse Clause | Rare | Plus ton sac est petit, plus ton score monte, mais perdre un de standard fait tres mal a la fiabilite. |
| double_or_nothing | Double or Nothing | Legendary | Si tu banques avec 3+ categories inutilisees, reward double; si tu rates le round suivant, penalite forte. |
| crackling_neon | Crackling Neon | Common | Le premier de a 1 de chaque round donne un petit bonus, mais le deuxieme donne un malus. |
| hot_streak_table | Hot Streak Table | Rare | Les clears consecutifs donnent un multiplicateur croissant, remis a zero sur un round rate. |

### J. Legendaries run-warping

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| house_algorithm | House Algorithm | Legendary | Au debut de chaque round, choisis entre 2 lois temporaires: score double sur une categorie, ou reserve enrichie mais target plus haute. |
| ghost_table | Ghost Table | Legendary | Une fois par round, un de actif peut compter comme la valeur de ton choix, mais sa meilleure face est ensuite reduite pour la run. |
| negative_vault | Negative Vault | Legendary | Gagne 1 slot de relique supplementaire plus tard ou un effet equivalent de capacite; en contrepartie, les communs apparaissent moins souvent. |
| dealer_eclipse | Dealer Eclipse | Legendary | Les effets base sur les des en reserve se declenchent deux fois, mais le premier shop de chaque acte est plus pauvre. |
| grand_revision | Grand Revision | Legendary | Une fois par run, reecris entierement la feuille pour un round: 3 categories sont remplacees par 3 copies specialisees. |
| black_box_accountant | Black Box Accountant | Legendary | Chaque score 0 ajoute un marqueur. Depense 3 marqueurs pour refaire un roll entier d'une categorie avant qu'elle soit verrouillee. |
| impossible_margin | Impossible Margin | Legendary | Si tu bats la cible de 50% ou plus, transforme une face basse en face haute sur deux des differents. |
| pit_choir | Pit Choir | Legendary | Les des mutates donnent aussi un bonus de reserve, les des de reserve donnent aussi un bonus de categorie. Relique de synergie totale. |

## Dice ideas

### A. Des d'entree depuis la reserve

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| relay_die | Relay Die | Uncommon | Quand ce de entre depuis la reserve, relance-le 2 fois et garde le meilleur resultat. |
| hook_die | Hook Die | Rare | Une fois par round, si ce de montre 1 ou 6, tu peux redraw 1 autre de actif depuis la reserve. |
| smuggler_die | Smuggler Die | Uncommon | Si ce de commence le round en reserve, la premiere fois qu'il entre en jeu il donne un bonus a la prochaine categorie scoree. |
| pit_boss_die | Pit Boss Die | Legendary | Une fois par round, apres le dernier lancer, tu peux echanger ce de avec un de de la reserve et garder la meilleure des deux valeurs affichees. |
| lobby_die | Lobby Die | Common | Quand ce de entre depuis la reserve, gagne +1 a sa valeur ce lancer seulement. |
| tunnel_die | Tunnel Die | Rare | Quand ce de entre depuis la reserve, il peut copier la valeur d'un autre de actif pour cette tentative. |

### B. Des qu'on veut garder

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| echo_die | Echo Die | Common | Si ce de est garde entre deux lancers, la prochaine categorie validee gagne un petit bonus. |
| anchor_die | Anchor Die | Common | Ce de gagne +1 s'il n'est pas reroll entre le premier et le dernier lancer. |
| stubborn_die | Stubborn Die | Uncommon | Plus ce de reste garde longtemps dans la tentative, plus son bonus de categorie monte. |
| simmer_die | Simmer Die | Uncommon | Si ce de reste garde sur deux rerolls, il donne un petit multiplicateur au score final. |
| frozen_die | Frozen Die | Rare | Tu peux choisir de ne plus reroll ce de; s'il reste fige jusqu'au score, il donne un bonus fort. |
| memory_die | Memory Die | Rare | Si sa valeur ne change pas entre deux lancers, son effet se retrigger. |

### C. Des specialises par categorie

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| locksmith_die | Unlocked Die | Common | Si une interaction reserve a eu lieu ce round, ce de donne un bonus sur Full House et Chance. |
| jackpot_bone | Jackpot Bone | Rare | Faces tres hautes. Si Cinq identiques clear le round avec ce de actif, augmente la recompense d'efficacite. |
| ladder_die | Ladder Die | Uncommon | Sequence of 5 gagne un bonus si ce de est 2, 3, 4, 5 ou 6 au moment du score. |
| housemate_die | Housemate Die | Common | Si Full House score avec ce de actif, gagne un petit bonus d'or. |
| trio_die | Trio Die | Common | Si 3 of a Kind est valide et que ce de fait partie du triplet, bonus fixe. |
| chance_chaos_die | Chance Chaos Die | Rare | Chance gagne un gros bonus avec ce de, mais Full House et Sequence sont legerement penalisees. |
| quartet_die | Quartet Die | Uncommon | 4 of a Kind gagne un bonus si ce de partage la valeur majoritaire. |
| crown_die | Crown Die | Rare | Ce de donne un bonus a la categorie avec la meilleure valeur de base du roll actuel. |

### D. Shape de valeurs et distributions non standard

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| bone_saw_die | Bone Saw Die | Rare | Faces tres polarisees. Gros bonus sur Cinq identiques et 4 of a Kind, mais malus si la categorie choisie score 0. |
| high_roller_die | High Roller Die | Uncommon | Faces orientees vers 4, 5, 6. Bonus sur Chance et Cinq identiques. |
| lowball_die | Lowball Die | Common | Faces basses et stables. Bonus sur Full House et 3 of a Kind. |
| oddball_die | Oddball Die | Common | Faces impaires seulement ou presque. Bonus si la categorie contient majoritairement des valeurs impaires. |
| evenline_die | Evenline Die | Common | Faces paires seulement ou presque. Bonus miroir de Oddball Die. |
| mirrored_die | Mirrored Die | Uncommon | Faces symetriques du type 1,1,3,4,6,6. Bonus si une autre valeur du roll matche une de ses extremites. |
| blackjack_die | Blackjack Die | Rare | Bonus si la somme totale du roll atteint exactement un seuil precis. |
| monochrome_die | Monochrome Die | Rare | Bonus multiplicatif si tous les des actifs sont dans la meme bande de valeurs: low ou high. |

### E. Des reactifs aux mutations

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| scaffold_die | Scaffold Die | Uncommon | La premiere mutation de face appliquee a ce de pendant la run est doublee. |
| ghost_die | Ghost Die | Legendary | Chaque fois qu'une categorie score 0 pendant que ce de est actif, transforme de facon permanente une de ses faces 1 en 6, si possible. |
| chisel_die | Chisel Die | Common | Quand ce de est mute, la categorie liee a sa meilleure face gagne un petit bonus au round suivant. |
| ink_die | Ink Die | Uncommon | Les mutations negatives appliquees a ce de sont reduites, les positives sont normales. |
| fossil_die | Fossil Die | Rare | Plus ce de a ete mute souvent, plus son bonus passif grandit. |
| wildforge_die | Wildforge Die | Rare | Une fois par run, reecrit deux de ses faces a la meme valeur de ton choix. |

### F. Des economie / tempo

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| broker_die | Broker Die | Common | Si le round est banque avec au moins 1 categorie inutilisee pendant que ce de est actif, gagne un petit bonus d'or. |
| ticket_die | Ticket Die | Common | Si tu n'utilises pas ton dernier reroll, ce de donne de l'or ou un petit bonus d'efficacite. |
| hush_die | Hush Die | Uncommon | Si tu scores sans reroll, ce de donne un bonus plus fort que la moyenne. |
| taxman_die | Taxman Die | Rare | Chaque shop visite avec ce de dans le sac donne une petite ristourne, mais son score personnel est mediocre. |

### G. Des control / retrigger / utility

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| card_sharp_die | Card Sharp Die | Rare | Si ce de entre depuis la reserve, il compte comme flexible +/-1 pour Sequence of 5 sur cette tentative seulement. |
| ricochet_die | Ricochet Die | Rare | Une fois par round, le bonus de categorie donne par un autre de actif est applique une deuxieme fois. |
| hinge_die | Hinge Die | Uncommon | Si ce de vaut exactement 3 ou 4, tu peux pivoter 1 autre de de +1 ou -1 pour cette tentative. |
| dealer_die | Dealer Die | Uncommon | Une fois par round, apres le premier lancer, regarde le prochain de de la reserve. |
| prism_die | Prism Die | Rare | Ce de peut compter comme odd ou even selon ce qui t'arrange au moment du score. |
| copycat_die | Copycat Die | Legendary | A la resolution, ce de copie le texte d'un autre de actif pour cette categorie. |

### H. Des maudits / high risk

| ID | Nom de travail | Rarete | Effet |
| --- | --- | --- | --- |
| burn_die | Burn Die | Uncommon | Gros bonus si sa valeur est 6, malus si sa valeur est 1. |
| debt_die | Debt Die | Rare | Donne beaucoup d'or si tu clear avec lui actif, mais fait monter le target du round suivant. |
| void_die | Void Die | Rare | Peut compter comme n'importe quelle valeur une fois par round, puis perd une face haute pour la run. |
| cracked_die | Cracked Die | Common | Distribution instable. Bonus si tu prends le risque de le garder jusqu'au dernier lancer. |
| siren_die | Siren Die | Rare | Si ce de entre depuis la reserve, gros bonus. S'il reste en reserve tout le round, petit malus global. |
| doom_die | Doom Die | Legendary | Si ce de finit un round a 1, gagne du scaling permanent. Si le round est perdu avec lui actif, penalite immediate. |

## Families les plus prometteuses a pousser vite

Priorites reliques:
- reserve / redraw / swap
- clear tot / efficacite / banking
- mutation de faces / croissance permanente
- duplication / remplacement / verrouillage de categories
- rescue / pity / anti-brick
- shop / thinning / qualite des offres

Priorites des:
- des qui veulent entrer depuis la reserve
- des qu'on veut garder sur plusieurs rerolls
- des specialises par categorie
- des maudits a haut upside
- des reactifs aux mutations
- des de control qui changent un autre de

## Shortlist MVP recommandee

Reliques les plus logiques a faire vite:
- Backroom Mirror
- Dealer's Glove
- Cold Table Insurance
- Split Contract
- Loaded Ledger
- Velvet Stamp
- House Coupon
- Patient Hand

Des les plus logiques a faire vite:
- Relay Die
- Echo Die
- Hook Die
- Locksmith Die
- Lobby Die
- Broker Die
- Hinge Die
- High Roller Die

## Notes d'implementation

Ce qui est deja compatible avec le runtime actuel:
- swap actif <-> reserve
- redraw d'un de actif depuis la reserve
- inspection de la reserve dans le snapshot
- mutation permanente des faces
- bonus de categorie ou bonus plats sur des actifs
- faux roll visuel sans physique reelle

Ce qui demandera plus de travail:
- duplication ou remplacement dynamique de categories
- effets "une fois par round" avec tracking propre par relique ou par de
- effets de rescue a la perte d'un round
- effets temporaires "sur cette tentative seulement"
- bonus d'efficacite modifies par relique ou par de
- regle de "contains" pour que certains builds puissent exploiter les sous-structures d'un roll
- vrai systeme de retrigger d'effet de de ou de categorie
- variantes de rarete ou d'editions sur reliques / des

