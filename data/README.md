# Data

- `figures.toml`: the figures the library knows. Each one names the motion
  model it uses (`kind`, implemented in Lean in `Contra/Figures.lean`), its
  usual length, tuning numbers, and what the caller says. The comments at the
  top of the file list the placeholders a `call` can use.
- `dances/*.dance`: dances, one per file. Run one with
  `contra --dance NAME`.

## Dance files

```
# Comments start with #.
title: Sampler
formation: duple improper

A1   8  long-lines
     8  allemande  who=larks hand=left turns=1½
A2   4  balance    who=partners
    12  swing      who=partners
```

Lines of the form `key: value` are header fields (`title`, `formation`, and
anything else you want to record, such as `author` or `source`). Every other
line is one figure:

```
[PART] [BEATS] FIGURE [key=value ...]
```

- `PART` (A1, A2, B1, B2, …) carries over from the line above if left out.
- `BEATS` defaults to the figure's usual length from `figures.toml`.
- `FIGURE` is a section name from `figures.toml`.
- Arguments:

| figure | arguments |
|---|---|
| balance, swing | `who=` |
| swing | `face=across` (default), `up` or `down` |
| allemande | `who=`, `hand=left/right`, `turns=` |
| chain | `who=larks/robins` |
| hey | `who=larks/robins` (who passes first, in the middle), `shoulder=right/left`, `amount=½` or `1` |
| circle | `places=` (circle left this many places) |
| star | `hand=left/right`, `turns=` |
| long-lines, face-new-neighbors | none |

`who` is `partners`, `neighbors`, `larks`, `robins`, `ones`, `twos`, or
explicit dancers like `L1+R2` (several groups: `L1+R2,L2+R1`). Dancers are
`L1`, `R1` (the 1s) and `L2`, `R2` (the 2s).

Numbers can be written `1.5`, `3/2` or `1½`. Any tuning number from
`figures.toml` can be overridden for one step, for example
`swing who=partners turns-per-beat=0.3`.

Formations: only `duple improper` so far.
