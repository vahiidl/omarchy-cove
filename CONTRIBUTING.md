# Contributing to Cove

Start with [the setup and recovery guide](docs/release.md) and [ownership notes](docs/live.md). For a bug, include Omarchy and Cove versions, display scale, exact steps and whether the problem survives returning to stock. Remove personal data from logs and screenshots.

Keep a change focused. Use original artwork and code under the project license and preserve third-party notices. Include a regression test that fails before the fix. For visual changes show light and dark states using staged data. For performance claims include the workload, baseline, sample count and tradeoffs.

Run `bash tests/check.sh` on Omarchy. Use [the isolated desktop labs](docs/testing.md) for interaction changes and `bash tests/release.sh` before distribution. Keep tests off the active compositor. GitHub Actions covers portable checks only.
