# forcecraft-app

Publishes the FieldCraft web app at https://app.forcecraft.io/.

`assemble.sh` builds the browser app (`apps/fieldcraft-web`, with Trunk) from the
tag of GitHub’s latest published stable FieldCraft release, the same way
FieldCraft’s own Pages workflow builds it, served from the root of this domain. A
workflow checks hourly and deploys when the tagged commit differs from the live
site. You can also run **Deploy** manually to rebuild that release. The live site
stays as it is until a stable release is published.
[FieldCraft releases](https://github.com/tangency-labs/fieldcraft/releases)

The source is in [tangency-labs/fieldcraft](https://github.com/tangency-labs/fieldcraft).

`assemble.sh` and the workflow are adapted from
[tangency-labs/pcbcraft-app](https://github.com/tangency-labs/pcbcraft-app)
(MIT OR Apache-2.0). This repository is licensed under
[MIT](LICENSE-MIT) OR [Apache-2.0](LICENSE-APACHE), at your option.
