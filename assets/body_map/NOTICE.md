# Body map artwork

`body_front.svg`, `body_back.svg` and the overlay paths in
`lib/core/widgets/body_map/wger_muscle_overlays.dart` are derived from the
muscle illustrations of the wger project
(https://github.com/wger-project/wger, `wger/core/static/images/muscles/`).

wger's repository is licensed AGPL-3.0-or-later and does not give these images
a separate license. Inkscape metadata was stripped and paths were regrouped;
the shapes are unchanged. Review the license before distributing the app.

wger muscle ids used (see `Muscle.front` and `Muscle.back`): 1 biceps brachii, 2 anterior
deltoid, 3 serratus anterior, 4 pectoralis major, 5 triceps brachii, 6 rectus
abdominis, 7 gastrocnemius, 8 gluteus maximus, 9 trapezius, 10 quadriceps
femoris, 11 biceps femoris, 12 latissimus dorsi, 13 brachialis, 14 obliquus
externus abdominis, 15 soleus.

Forearms, lower back and adductors have no wger art. Their overlays
(`lib/core/widgets/body_map/custom_muscle_overlays.dart`, ids 101+) were traced
for this app over the same silhouettes.
