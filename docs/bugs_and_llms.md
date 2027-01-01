# Think Before You Ask Your LLM to Find Bugs

LLMs have made finding bugs in code incredibly easy. Almost too easy.

Every issue or pull request submitted creates work for a real human being. It
needs to be triaged, reviewed, and potentially addressed. That takes time, and
as the saying goes, time is money.

When an open source maintainer spends time investigating your issue, that's time
they're not spending on their day job, with their family, or doing something
they enjoy.

Remember: this project is maintained by an open source developer. They aren't
paid or compensated in any way for maintaining this code.

## What Should I Do When I Find a Bug?

Before submitting an issue, consider whether someone is likely to encounter
it in the real world.

- What are the actual implications of this bug?
- Does fixing it meaningfully improve the project?
- Can you articulate *why* this change is needed?
- Is this a problem users will encounter, or am I just looking for a way to
  contribute?

Not every bug needs to be fixed. Sometimes a fix introduces more complexity than
the original problem warrants.

A complicated fix can add significant technical debt, making future development
and maintenance harder. That's a recipe for developer frustration and burnout.

## What Is a Bug?

A bug is a software defect: behavior that differs from what the author intended.

Some bugs have serious consequences, such as data loss, security
vulnerabilities, or performance problems. Others are largely harmless.

The fact that something can be identified as a bug doesn't automatically mean
it's worth fixing.

## What Makes a Good Bug Report?

LLMs love finding obscure edge cases.

*"When the user sets their language to Kurdish, tries to read a file with two
emojis in its filename, and it's a non-leap year, the program crashes."*

Technically, that's a bug. But is it a realistic scenario? Is anyone likely to
encounter it? Would fixing it make the project better, or would it introduce
unnecessary complexity and technical debt?

Keep proposed fixes as simple as possible. A two line fix is much more likely to
be accepted than a 50-line tangle of unreadable code that touches seven
different files.

Focus on practical problems, not theoretical perfection.

## Should I Submit This Bug?

If the bug has a meaningful impact on the project or its users, absolutely.
Submit it.

If the problem is unlikely to occur in the real world, the proposed fix
significantly complicates the codebase, or investigating it would create
significant work for the maintainer, think twice.

**Just because your LLM found a bug does not mean someone needs to fix it.**

Remember that there's a real person on the other end of that issue or pull
request. Respect their time.

See also: [The Future of libjpeg-turbo][libjpeg-turbo]

[libjpeg-turbo]: https://github.com/libjpeg-turbo/libjpeg-turbo/discussions/959
