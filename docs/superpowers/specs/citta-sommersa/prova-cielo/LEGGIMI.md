# Prova usa e getta del cielo (seconda tappa)

Pezzi provati in una copia del gioco, da riscrivere nel modo giusto: non sono codice finito. Godot ignora questa cartella.

| File | Che cosa fissa |
|---|---|
| `star_sky.gd` | Forma, posto nel cielo e nella pagina, linee e nomi delle 40 stelle |
| `star_field.gd`, `star.gdshader` | Stelle e linee nel cielo delle stanze, ferme sullo schermo come la luna, con il riflesso |
| `star.tscn`, `star_near.gdshader` | Aspetto della stella caduta (3.4 è un po' grande: 2.6) |
| `night_only.gd` | Contenuti che al tramonto non esistono |
| `sky_page.gd` | Disposizione della pagina, guardata a 1280×720, 1024×768 e 1560×720 |
| `star_cloak.gdshader` | Mantello di stelle, su `Knight_Cape` e `Mage_Cape` |
| `alba.diff` | Colori del mattino dentro `dusk.gdshaderinc` |
| `test_prova_stelle.gd` | Le sette stelle si prendono col lume e mai senza |
