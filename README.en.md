<div align="center">

# ht-personal-standard

![docs](https://img.shields.io/badge/docs-standard-blue)

Personal standards, for reference only. Judgement criteria written as rules, so an instance can be checked without recalling the conversation that produced it.

[中文](README.md)

</div>

## About

These are standards I wrote for myself, not a general standard. Naming, documentation, and anything else that will be done again and again — set down as rules in my own way, kept here so they can be looked up later.

Rules say how things should be, not what happens to be on this machine. A criterion has to work in both directions — a compliant instance and a non-compliant one must both be decidable. Cover only the compliant side and you have judged half of it.

Format follows the object being constrained. Put two standards on different subjects side by side; if their section names match, the template won.

## Getting Started

Open `docs/` and go into the folder named after the thing at hand. The standard inside is the criterion — check the instance against it line by line.

## Usage

Given an instance, judge it in three steps:

1. Decide which standard applies first. If the subject does not match, there is no criterion; do not force a nearby one.
2. Check both directions — compliant and non-compliant. If only the compliant side matches, the criterion is half missing.
3. If it cannot be judged, the criterion has a gap. Go back and fix that standard; do not improvise a verdict on the spot.

## Limits

The rules come from personal experience, not industry consensus. Being non-compliant only means it does not fit this way of working; it does not mean it is wrong.

The same task in a different team or project may need different criteria. Check that the premises match before copying anything.

Only what I actually use is collected here. Cases I have not met are not in it.

## Layout

    docs/
    ├── <standard>.md            single standard
    ├── <subject>/               several standards on one subject
    │   ├── <standard>.md
    │   └── <assets>/            shared assets
    └── <name>/                  standard with assets
        ├── README.md
        └── <assets>/

The folder name is the subject name, so opening it tells you what is inside. No separate index. When a standard needs images or other assets, the `.md` becomes a folder of the same name — its body defaults to `README.md` (renameable) and assets go in a sibling asset folder (any name). Several standards on one subject share the subject folder's asset folder.

Only repository-level files sit at the root; the standards themselves live under `docs/`: `AGENTS.md` governs how standards are written here, `README.md` and `README.en.md` are the introduction, and `LICENSE` holds the licence terms.

## Licence

MIT License, see `LICENSE`.

## Sponsor

If this helped, you can buy me a coffee.

<img src="docs/项目规范/resources/微信.png" width="240" alt="WeChat payment code">

WeChat: scan to support

<img src="docs/项目规范/resources/支付宝.jpg" width="240" alt="Alipay payment code">

Alipay: scan to support
