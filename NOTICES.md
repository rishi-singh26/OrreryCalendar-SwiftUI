# Third-party notices

## Astronomy Engine

This app vendors the C implementation of **Astronomy Engine** to compute planet
positions and Moon phase entirely on-device, with no network dependency.

- Project: https://github.com/cosinekitty/astronomy
- Author: Don Cross <cosinekitty@gmail.com>
- Version pinned: **v2.1.19** (`source/c/astronomy.h`, `source/c/astronomy.c`)
- License: MIT — see [`AstronomyEngine/LICENSE`](AstronomyEngine/LICENSE)

The vendored files are unmodified except for a short provenance comment prepended
to each noting the pinned tag. To update to a newer release, re-fetch both files
from the desired tag and update the comment, this notice, and the version and
license text in
[`AcknowledgementsView.swift`](Orrery/Features/Acknowledgements/AcknowledgementsView.swift).

## Website

The website built from `web/` also uses these. Their licence texts are published with it in
[`licenses.txt`](web/public/licenses.txt). The site's
[acknowledgements page](web/acknowledgements.html) credits the same work and the 3D models below, so keep it in step.

- **Astronomy Engine** (JavaScript package `astronomy-engine`, v2.1.19), MIT
- **three.js**, MIT, https://github.com/mrdoob/three.js
- **Inter**, SIL Open Font License 1.1, https://github.com/rsms/inter
- **JetBrains Mono**, SIL Open Font License 1.1, https://github.com/JetBrains/JetBrainsMono

## 3D planet models

Bundled in [`Orrery/Resources/Models`](Orrery/Resources/Models), and converted copies in
[`web/public/models`](web/public/models).

| Planet | Model | Author | Licence |
| --- | --- | --- | --- |
| Mercury | [Mercury enhanced color](https://sketchfab.com/3d-models/mercury-enhanced-color-5931d130a5204419b3323dd41f3506b1) | kongle | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| Venus | [Venus](https://sketchfab.com/3d-models/venus-d497ce25553447f3b7b679110c85cfa1) | Akshat | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Earth | [Earth](https://sketchfab.com/3d-models/earth-41fc80d85dfd480281f21b74b2de2faa) | Akshat | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Mars | [Planet Mars - NASA Mars Landing 2021](https://sketchfab.com/3d-models/planet-mars-nasa-mars-landing-2021-f735027736264c41b980193ee0aaf651) | Thomas Flynn | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| Jupiter | [Jupiter 3D Model](https://science.nasa.gov/resource/jupiter-3d-model/) | NASA Visualization Technology Applications and Development (VTAD) | [NASA media guidelines](https://www.nasa.gov/nasa-brand-center/images-and-media/) |
| Saturn | [Saturn 3D Model](https://science.nasa.gov/resource/saturn-3d-model/) | NASA Visualization Technology Applications and Development (VTAD) | [NASA media guidelines](https://www.nasa.gov/nasa-brand-center/images-and-media/) |
| Uranus | [Uranus 3D Model](https://science.nasa.gov/resource/uranus-3d-model/) | NASA Visualization Technology Applications and Development (VTAD) | [NASA media guidelines](https://www.nasa.gov/nasa-brand-center/images-and-media/) |
| Neptune | [Neptune](https://sketchfab.com/3d-models/neptune-947a405a0a4348f9a49ff4bd3ed3cc4b) | Akshat | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

The models were converted from USDZ to glTF for the web, with textures recompressed and the largest scaled down. The converted Mercury model is shared under the same CC BY-SA 4.0 licence.
