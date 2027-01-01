# 069 Žížalka jako 3D model

Stav: **zadáno zadavatelem** pro 0.3.1, podrobnosti navrhla AI a čekají na kontrolu (H710 až H712, T124, T125).
Účel: malovaná žížalka byla široká asi 100 bodů a zvětšená rozmazaná. Model je ostrý a ohýbá se.

| Když | Pak |
|---|---|
| žížalka kouká z díry, z důlku nebo z hlíny | je růžová, kulatá, s jemnými kroužky, velkýma lesklýma očima a malou pusou; rozhlíží se celým tělem a občas mrkne |
| je duhová | má stejné tělo, hlavu červenou a každý kroužek jinak barevný |
| vykukuje nebo se schovává | vysouvá se ze země předkloněná a narovná se, až je venku |
| ji kuřátko vytahuje | natáhne se, potom ji hlína pustí a visí celá nad zemí a mrská se |
| kuřátko najde duhovou pod kamenem | vytáhne ji z důlku, potom zmizí |

Vykouklá měří 0,6 m, celá 1 m, v kmeni je o třetinu menší (0,66) a pod kamenem o pětinu (0,8). Jedno vykouknutí trvá
2,4 s. Model i barvy dělá `tools/build_small_animals.sh worm`, pohyb `world/worm_body.gd`.

## Co se nedělá

- Hlína, díra ani stín k žížalce nepatří, kreslí je ten, kdo ji staví.
- Ikony žížalky v ukazatelích zůstávají malované. Kdy a kde se žížalky hledají, se tímhle nemění.
