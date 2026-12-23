# Stage 0 — How Programs Run, npm, and Git

**Audience:** Someone who knows nothing about Playwright or TypeScript yet.
**Goal:** Understand what happens when a test runs, what the project files mean, and how Git fits in — well enough to explain it in an interview.

**Lessons in this document**

| Lesson | Topic |
|--------|-------|
| 0.1 | How programs run: code, Node.js, TypeScript, npm |
| 0.2 | `package.json`, lock file, `node_modules`, scripts, "build" |
| 0.3 | Git basics and `.gitignore` |

Every lesson ends with **Q&A with answers**. A **glossary** is at the end.

---

# Lesson 0.1 — What actually happens when a test runs

## 0.1.1 What is a program?

A **program** is a list of instructions written in text that a computer can carry out. The text is called **code**. The language you write it in is a **programming language**.

A computer cannot read English or TypeScript directly. Another program has to run your code. That program is a **runtime** or an **interpreter**.

## 0.1.2 What is JavaScript?

**JavaScript (JS)** is a programming language originally built for web pages. It makes buttons, menus and forms work in the browser. Later, people made it possible to run JavaScript outside the browser too. That led to Node.js.

## 0.1.3 What is Node.js?

**Node.js** is a runtime that runs JavaScript on your computer, with no browser needed.

- Playwright tests are programs.
- **Node.js runs them.**
- Without Node installed, `npm test` cannot start.
- If Node is installed but Windows cannot find it, you get "node is not recognized". That is a **PATH** problem. PATH is the list of folders the operating system searches when you type a command. This is exactly why Playwright MCP failed at the start of this course, until Node was added to PATH.

## 0.1.4 What is TypeScript?

**TypeScript (TS)** is JavaScript with extra labels called **types**. A type says what kind of value something is, such as text or a number.

- Node cannot run TypeScript directly.
- Tools convert (**transpile**) your `.ts` files into plain JavaScript first.
- Playwright does this automatically when tests run.
- The labels help your editor catch mistakes **before** you run anything.

```text
You write:        test.spec.ts      (TypeScript)
                       |
                Playwright converts it
                       |
Node.js runs:     JavaScript
                       |
Playwright drives:     a real browser
                       |
Browser opens:         playground.qatools.dev
```

## 0.1.5 Three different things that get confused

| Thing | What it is | Example |
|-------|-----------|---------|
| **Your test code** | Instructions you write | `home.spec.ts` |
| **Node.js** | The program that runs your code | Started by `npm test` |
| **The website under test** | The app you are checking | playground.qatools.dev |

When a test fails, the cause is usually in the first or third row: wrong code, or the page behaving differently than expected. It is rarely Node itself.

## 0.1.6 What is npm?

**npm** (Node Package Manager) installs **packages**. A package is someone else's ready-made code that you reuse.

- Playwright is a package: `@playwright/test`.
- TypeScript is a package: `typescript`.
- npm downloads them into a folder called `node_modules`.

**`npx`** runs a package's command without installing it globally, for example `npx playwright install`.

## 0.1.7 What is `package.json`?

A plain text file listing the project's name, the packages it needs, and shortcuts called **scripts**, such as `"test": "playwright test"`. When you type `npm test`, npm looks up the `test` script and runs what is written there. Lesson 0.2 covers it in full.

## Lesson 0.1 — Q&A with answers

**1. What program actually runs your test code: TypeScript, Node.js or the browser?**
**Node.js.** TypeScript is only the language you write in, and it is converted to JavaScript first. The browser does not run your test code; it is driven by it and displays the website.

**2. Why can't Node run a `.ts` file directly?**
Node only understands JavaScript. TypeScript adds type labels that are not valid JavaScript. A tool has to strip or convert them first (transpiling). Playwright does that conversion automatically when tests run.

**3. What does npm do?**
It downloads and manages **packages** (reusable code written by others), such as `@playwright/test` and `typescript`. It also runs the scripts in `package.json`, like `npm test`.

**4. Name the three different things in the table in 0.1.5.**
Your **test code** (for example `home.spec.ts`), **Node.js** (the program that runs it), and the **website under test** (playground.qatools.dev).

**5. If `npm test` says "node is not recognized", which part is missing?**
**Node.js**, or more exactly Node is not on the system **PATH**. Node may be installed, but the operating system cannot find it.

---

# Lesson 0.2 — `package.json`, lock file, `node_modules`, scripts

## 0.2.1 What is `package.json`?

It is the **manifest** (identity card and shopping list) of a Node project. It is a text file in a format called **JSON**.

**JSON basics**

- Data is written as `"key": value` pairs.
- Curly braces `{ }` group a set of pairs.
- Text is always in double quotes. Numbers and `true`/`false` are not.
- Pairs are separated by commas, with no comma after the last one.

Example of what a Playwright project's file looks like:

```json
{
  "name": "playwirght",
  "version": "1.0.0",
  "scripts": {
    "test": "playwright test",
    "test:headed": "playwright test --headed"
  },
  "devDependencies": {
    "@playwright/test": "^1.65.1",
    "typescript": "^7.0.2",
    "@types/node": "^26.6.11"
  }
}
```

## 0.2.2 Each section explained

**`name` and `version`:** the project's identity. For a test project it is mostly for show, because you are not publishing it.

**`scripts`:** named shortcuts.

- `npm test` runs the text next to `"test"`, which is `playwright test`.
- For other names you type `npm run <name>`, for example `npm run test:headed`.
- Everyone on the team and the CI server types the same short command instead of long ones with flags.

**`devDependencies`:** packages needed to **develop and run** the project.
**`dependencies`:** packages needed when the finished product **runs for real users**.

A test-only project mostly uses `devDependencies`, because tests are not shipped to customers. `dependencies` are the ingredients in the meal you sell; `devDependencies` are the kitchen tools.

## 0.2.3 Version numbers like `^1.65.1`

Versions have three parts: **major.minor.patch**, here 1.65.1.

| Part | Changes when | Risk |
|------|-------------|------|
| Major (1) | Breaking changes | High |
| Minor (65) | New features, backwards compatible | Low |
| Patch (1) | Bug fixes | Very low |

The **`^`** (caret) means "this version or any newer one with the same major number". So `^1.65.1` allows 1.66.0 but not 2.0.0. This is why we need the lock file.

## 0.2.4 `package-lock.json`

`package.json` says "something like 1.65.1 or newer". Today that might resolve to 1.65.1; next month it could resolve to 1.70.0. Two teammates could end up with different versions, and a test could pass on your laptop but fail in CI.

`package-lock.json` is a **record of the exact versions** npm actually installed, including packages that your packages depend on (transitive dependencies).

- You **commit it to git**.
- It makes every machine install the identical set.
- You never edit it by hand. npm updates it.

## 0.2.5 `node_modules`

The folder where npm puts downloaded packages. It is created when you run `npm install`.

- It is **huge**, often thousands of files.
- It is **not committed to git**. It can be recreated from `package.json` plus the lock file.
- If you delete it, nothing is lost. Run `npm install` again.
- Your code uses it automatically. When you write `import ... from '@playwright/test'`, Node looks inside `node_modules`.

## 0.2.6 `npm install` vs `npm ci`

| Command | What it does | When to use |
|---------|-------------|-------------|
| `npm install` | Installs what is needed; may update the lock file | On your laptop |
| `npm install <name>` | Adds a new package and records it in `package.json` | Adding a dependency |
| `npm ci` | Installs **exactly** what the lock file says, deletes `node_modules` first, fails if the lock file does not match | **CI servers**, for repeatable runs |

## 0.2.7 Browsers are not in `node_modules`

The Playwright **package** is code that controls a browser, but the actual browser programs are separate large downloads.

```text
npm install            -> Playwright code goes into node_modules
npx playwright install -> browser programs go into a Playwright cache folder
```

You run the second command once per machine, or once per CI image. That is why a fresh clone needs two steps before tests will run.

## 0.2.8 What does "build" mean here?

In some languages (Java, C#) you **compile** the project into a file before running it. In a Playwright project:

- There is **no separate build step** before each run.
- Playwright converts TypeScript on the fly when you run tests.
- You run `npm install` only when packages change, and install browsers once.
- After that you run `npm test` as often as you like.

## 0.2.9 What is `@playwright/test`, and what does `@latest` mean?

- **`@playwright/test`**: the package name. `playwright` between `@` and `/` is the **scope** (like an owner name); `test` is the package within it.
- **`@playwright/test@latest`**: the same package with a version request. `@latest` means "newest version available right now".
- In `package.json` we **pin a range** (`^1.65.1`), so upgrades are deliberate.
- With `npx @playwright/mcp@latest` (used for MCP) we ask for the newest tool every time. That is fine for a helper tool, but not for test code.

## 0.2.10 The full chain

```text
git clone                    -> source code arrives (no node_modules yet)
npm ci                       -> node_modules built from lock file
npx playwright install       -> browsers downloaded
npm test                     -> runs the "test" script -> "playwright test"
```

## Lesson 0.2 — Q&A with answers

**1. What is the difference between `package.json` and `package-lock.json`?**
`package.json` is what **you** edit: the packages you want (as version ranges) and the scripts. `package-lock.json` is what **npm** writes: the exact versions it installed, so every machine gets the same result.

**2. Why is `node_modules` not committed to git?**
It is huge and fully re-creatable from `package.json` and the lock file. Committing it would bloat the repository and cause pointless conflicts.

**3. What does `^1.65.1` allow?**
Any version with major 1 that is 1.65.1 or newer, such as 1.66.0 or 1.70.2. It does **not** allow 2.0.0, because a new major version may contain breaking changes.

**4. Do you "build" before every `npm test`?**
No. There is no separate build step. Playwright converts TypeScript while it runs. You re-run `npm install` only when packages change, and install browsers once per machine.

**5. When would you use `npm ci` instead of `npm install`?**
On **CI servers**, or whenever you want a clean, exact install. It installs precisely what the lock file lists and fails if the files disagree, which makes pipeline runs repeatable.

**6. Where do the browsers come from, if not `node_modules`?**
From `npx playwright install`, which downloads browser programs into a separate Playwright cache folder.

**7. `dependencies` vs `devDependencies` in a test-only project?**
Tests are tools used during development and CI, not part of a shipped product. So packages like `@playwright/test` and `typescript` go in `devDependencies`.

---

# Lesson 0.3 — Git basics

## 0.3.1 What is version control?

**Version control** records every change made to your files over time. It lets you go back to an earlier version, see who changed what and when, and let many people work on the same project without overwriting each other.

**Git** is the most widely used version control tool. A project tracked by Git is a **repository** (or **repo**).

## 0.3.2 Key words

| Word | Meaning |
|------|---------|
| **Repository (repo)** | The project folder plus its full history |
| **Commit** | A saved snapshot of your changes, with a message |
| **Branch** | A separate line of work, so your changes do not affect others until ready |
| **Remote** | A copy of the repo on a server (GitHub, GitLab, Azure DevOps) |
| **Clone** | Download a copy of a remote repo to your machine |
| **Push** | Upload your commits to the remote |
| **Pull** | Download others' new commits and merge them into yours |
| **Pull request (PR)** | A request to merge your branch into the main one, so teammates review it first |
| **Merge** | Combine one branch's changes into another |
| **Merge conflict** | Two people changed the same lines, so Git cannot decide which to keep |

## 0.3.3 The three areas of a change

```text
Working folder  ->  Staging area  ->  Local repository  ->  Remote
 (your edits)       (git add)         (git commit)          (git push)
```

- **Working folder:** the files you see and edit.
- **Staging area:** a waiting room where you choose which changes go into the next commit.
- **Local repository:** your saved commits, on your machine.
- **Remote:** the shared server copy.

## 0.3.4 Commands you will use daily

```bash
git clone <url>              # download a repo
git status                   # what changed? what is staged?
git add <file>               # stage a file (git add . stages everything)
git commit -m "message"      # save a snapshot with a message
git push                     # upload commits
git pull                     # download and merge others' commits
git branch                   # list branches
git checkout -b my-branch    # create and switch to a new branch
git switch main              # switch to an existing branch
git log --oneline            # short history
git diff                     # see exact changes not yet staged
```

## 0.3.5 A typical working day

1. `git pull` on `main` to get the latest.
2. `git checkout -b add-shop-login-test` to start your own branch.
3. Write your test.
4. `git status` to check what changed.
5. `git add` your files, then `git commit -m "Add Shop login test"`.
6. `git push` the branch.
7. Open a **pull request**. A teammate reviews it and, if CI passes, it is merged.

## 0.3.6 What to commit and what not to

| Commit | Do not commit |
|--------|---------------|
| Test code, page objects, config | `node_modules/` (re-creatable) |
| `package.json` and `package-lock.json` | `.env` (secrets) |
| Test data files | `test-results/`, `playwright-report/` (generated) |
| Documentation | Logs, temporary files |

## 0.3.7 `.gitignore`

A text file listing paths Git should **ignore**, so they never appear in `git status` or get committed. Ours contains:

```text
node_modules/
test-results/
playwright-report/
playwright/.cache/
.env
*.log
```

- A line ending in `/` means a whole folder.
- `*.log` means "any file ending in .log" (`*` is a wildcard).
- `.env` is listed because it will hold secrets (passwords, tokens), which must never reach the remote.

## 0.3.8 Good commit messages

- Short, in the present tense: "Add login test for Shop".
- Say **what**, and **why** if it is not obvious.
- Avoid "fix", "update" or "changes" on their own. They tell the next person nothing.

## 0.3.9 Merge conflicts

If you and a teammate edit the same lines, Git stops and marks the file:

```text
<<<<<<< HEAD
your version of the line
=======
their version of the line
>>>>>>> their-branch
```

You edit the file to keep the correct result, remove the markers, then `git add` and `git commit`. Small, short-lived branches mean fewer conflicts.

## 0.3.10 Why this matters for test automation

- Tests are code, so they are **reviewed in pull requests** like any other code.
- CI pipelines **start from a git clone**, then run `npm ci` and `npm test`.
- A PR that fails the test pipeline usually cannot be merged.
- Secrets in git history are a security incident. `.gitignore` is your first defence.

## Lesson 0.3 — Q&A with answers

**1. What is the difference between a commit and a push?**
A **commit** saves a snapshot on **your own machine**. A **push** uploads your commits to the **remote** server so others can see them.

**2. Why work on a branch instead of directly on `main`?**
It isolates your unfinished work so it cannot break shared code, and it lets teammates review your changes in a pull request before they are merged.

**3. What is a pull request?**
A request to merge your branch into another (usually `main`). It is where teammates review the code and where automated checks, such as a CI test run, happen.

**4. Name three things that should not be committed in this project, and why.**
`node_modules/` (huge and rebuilt by `npm install`), `.env` (contains secrets), and `test-results/` / `playwright-report/` (generated output that differs every run).

**5. What does `git add` do?**
It moves chosen changes into the **staging area**, marking them for the next commit. Nothing is saved permanently until you run `git commit`.

**6. What is a merge conflict, and how do you resolve one?**
It happens when two branches change the same lines and Git cannot decide which to keep. You open the marked file, choose or combine the correct lines, delete the conflict markers, then `git add` the file and commit.

**7. How does Git connect to a CI pipeline?**
The pipeline starts by cloning the repo (or checking out your branch), then installs packages and runs the tests. The result is often shown on the pull request, and a failure can block the merge.

---

# Stage 0 — Mixed review (interview-style)

Try answering aloud before reading the answers.

**1. Walk me through what happens when a new teammate clones the repo and runs the tests.**
Clone the repo (no `node_modules`). Run `npm ci` to install exact packages from the lock file. Run `npx playwright install` to download browsers. Run `npm test`, which runs the `test` script, `playwright test`. Node runs the converted TypeScript, and Playwright drives the browser.

**2. Why does a Playwright project have no "build" step?**
Playwright converts TypeScript on the fly while running tests, and the output is not a shippable product. The only repeated steps are installing packages when they change and installing browsers once.

**3. A test passes locally but fails in CI. Name two Stage 0 reasons this could happen.**
Different package versions (a missing or ignored lock file, using `npm install` instead of `npm ci`), or browsers not installed or a different Node version on the CI machine.

**4. Why should the lock file be committed but not `node_modules`?**
The lock file is small and guarantees identical versions everywhere; `node_modules` is large and rebuilt from it.

**5. Someone committed a `.env` file with a password. What do you do?**
Treat it as a security incident: rotate (change) the password, remove the file from the repository, add `.env` to `.gitignore`, and note that the secret remains in git history, so rotating it matters most.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Branch** | A separate line of work in Git |
| **CI** | Continuous Integration: a server that automatically builds and tests code on every change |
| **Clone** | Download a copy of a repository |
| **Code** | Text instructions a computer follows |
| **Commit** | A saved snapshot of changes in Git |
| **Dependency** | A package your project needs |
| **JSON** | A text format for data, written as `"key": value` pairs |
| **Lock file** | `package-lock.json`, the exact versions npm installed |
| **Merge conflict** | Two changes to the same lines that Git cannot combine on its own |
| **Node.js** | A runtime that runs JavaScript outside the browser |
| **npm** | Node Package Manager, which installs packages and runs scripts |
| **npx** | Runs a package's command without installing it globally |
| **Package** | Reusable code from others, installed with npm |
| **PATH** | The list of folders the operating system searches for commands |
| **Pull request** | A request to merge a branch, with a review step |
| **Remote** | A repository copy on a server |
| **Repository** | A project folder with its full Git history |
| **Runtime** | A program that runs your code |
| **Script** | A named shortcut in `package.json` |
| **Transpile** | Convert TypeScript into JavaScript |
| **Type** | A label saying what kind of value something is |

---

*End of Stage 0. Next: Stage 1 — TypeScript from zero.*