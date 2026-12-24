# Project instructions

Before any work in this repository, read
[the shared instructions](resources/extend/agents.md) in full and follow them.
This file adds what is specific to this repository, and wins where the two
differ. In particular, never merge a pull request without a clean audit of its
final code commit.

# This project

These drivers connect two Control4 projects. Keep behavior shared by its drivers
in `src`, outside `src/extend` and `src/lib`.
