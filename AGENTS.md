# Project instructions

Before any work in this repository, read
[the shared instructions](resources/extend/agents.md) in full and follow them.
This file adds what is specific to this repository, and wins where the two
differ. In particular, never merge a pull request without a clean audit of its
final code commit.

# This project

These drivers connect two Control4 projects. Keep behavior shared by its drivers
in `src`, outside `src/extend` and `src/lib`.

# Template copies

A file taken from the Finite Labs template stays as delivered, apart from
Copier's rendering of the project's answers and a change the owner approved as
pending upstream. Record such a change in `documentation/template-reuse.md` with
its files and its upstream pull request. Take the files as delivered once that
request merges or closes. Restore any other changed copy you find.
