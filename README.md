# nix-overlay

Shared Nix packages for Portal Wholesale (`overlays.default`, `packages.<system>.*`),
and the one nixpkgs pin every Portal repo builds against.

## The shared nixpkgs pin

`flake.lock` here is the single source of the Portal nixpkgs revision. Each
consumer declares

```nix
portal-overlay.url = "github:Portal-Wholesale/nix-overlay";
nixpkgs.follows = "portal-overlay/nixpkgs";
```

so bumping `portal-overlay` in a consumer's lock moves its nixpkgs with it.
Consumers: cms, brand-builder, deploy-orchestrator, agent-console,
app-dashboard, maintenance-redirect, and clan. Clan's `portal-overlay` input
deliberately does not follow clan's own nixpkgs (clan tracks nixos-26.05).

## How a bump reaches every repo

1. **Here, Monday 14:00 UTC.** `update-flake-inputs.yml` opens one
   `flake.lock: update all inputs` PR and enables auto-merge; it merges when
   Nixbot is green. A bump needs no human action. To bump sooner, run the
   workflow by hand (or pin a revision in a normal PR); the change then reaches
   the consumers on their next slot.
2. **Each consumer, on its own weekly slot after Monday 14:00**, advances
   `portal-overlay` and so its nixpkgs. Most repos run
   `DeterminateSystems/update-flake-lock` (one PR for all inputs); cms runs
   `mic92/update-flake-inputs` with `portal-overlay` as its own lane C, and clan
   updates by hand-merged PRs. No cross-repo token is used: the order comes from
   the slots, not from triggers.

Slots are staggered so Nixbot builds one repo at a time:

| Repo | Slot (UTC) | Merge |
| --- | --- | --- |
| nix-overlay | Mon 14:00 | auto, on green |
| maintenance-redirect | Mon 16:30 | auto, on green |
| app-dashboard | Mon 17:30 | auto, on green |
| brand-builder | Mon 18:00 | auto, on green |
| agent-console | Tue 14:00 | by hand, weekly; no Nixbot there, so no required checks (auto-merge is deliberately off) |
| deploy-orchestrator | Tue 17:00 | auto, on green |
| cms | Tue 16:00 | human squash-merge once required buildbot checks (nix-eval, nix-build) are green and the lane-C soak is done (`portal-overlay` is its weekly lane C); Wed 16:00 runs lane A |
| cms (squash-schema) | Mon 17:00 | Nixbot job unrelated to the pin; listed so no slot lands on it |
| clan | Thu 16:00 | by hand; Deploy Bot owns `cms-*` and `virtual-machine-cli` |

When adding a repo, give it a slot after Monday 14:00 and keep slots at least
30 minutes apart.

## Rules

- A consumer's nixpkgs never goes backwards: the shared pin is only ever moved
  forward, and a consumer must not be updated from an older overlay revision.
- If the Monday PR here has not merged when a consumer's slot fires, that
  consumer picks the bump up the following week. Merge it first, or dispatch
  the consumer's `Update Flake Inputs` workflow afterwards.
- Pinning a package to an older nixpkgs revision (for example `libvips_8_18`
  for `imgproxy_4`) is done inside the overlay, not by pinning a consumer.
