# machine.d

The default profile of each machine, in `machine.d/<hostname>.conf`. The file
holds a single line, the profile name:

```sh
echo desktop > machine.d/$(hostname).conf
```

Without it `dot` guesses, and `dot status` says from what.

The `*.conf` files here are **not versioned**: the repository is public and a hostname
has no business in it. Only this README is.

Not to be confused with `modules/x11-dwm/.config/dwm/machine.d/<hostname>.sh`, which
holds the xinput ids of each machine and belongs to the dwm config.
