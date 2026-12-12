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
