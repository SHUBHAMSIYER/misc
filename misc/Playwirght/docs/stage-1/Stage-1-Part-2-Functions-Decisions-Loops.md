# Stage 1, Part 2 — TypeScript from Zero: Functions, Decisions and Loops

**Audience:** Someone who knows nothing about TypeScript or Playwright yet.
**Goal:** Be able to write and read functions, make decisions in code, and repeat code with loops, and explain them in an interview.

**Lessons in this document**

| Lesson | Topic |
|--------|-------|
| 1.3 | Functions, parameters, return types, arrow functions, callbacks, function types, scope |
| 1.4 | Decisions (`if`, `switch`, ternary, truthy/falsy) and loops (`for`, `for...of`, `while`) |

Part 1 (Lessons 1.1 and 1.2) is in a separate PDF. **Practise in** the [TypeScript Playground](https://www.typescriptlang.org/play). Every lesson ends with **Q&A with answers** and **practice with suggested answers**. A **glossary** is at the end.

---

# Lesson 1.3 — Functions

Up to now, every line of code ran once, top to bottom. A **function** lets you name a block of code and run it whenever you want, with different inputs each time. Playwright tests are built from functions, so this lesson matters a lot.

## 1.3.1 What is a function?

A **function** is a named, reusable block of code that takes some **inputs**, does something, and can give back an **output**.

Think of a kettle: you put water in (input), it heats (the work), and you get hot water out (output).

```typescript
function add(a: number, b: number): number {
  return a + b;
}

const result = add(2, 3);   // result is 5
```

| Part | Meaning |
|------|---------|
| `function` | Keyword that says "I am defining a function" |
| `add` | The function's name |
| `(a: number, b: number)` | The **parameters**: named inputs, each with a type |
| `: number` (after the parentheses) | The **return type**: what kind of value comes out |
| `{ ... }` | The **body**: the code that runs |
| `return a + b;` | Sends the output back to whoever called the function |
| `add(2, 3)` | **Calling** the function with **arguments** `2` and `3` |

## 1.3.2 Parameters vs arguments

These two words get mixed up, and interviewers like them.

- **Parameters** are the names in the function **definition**: `a` and `b`.
- **Arguments** are the actual values you pass **when calling**: `2` and `3`.

```typescript
function greet(name: string): string {      // name is a parameter
  return `Hello, ${name}`;
}

greet('Alice');                              // 'Alice' is an argument
```

TypeScript checks that your arguments match the parameter types:

```typescript
add(2, 3);        // fine
add(2, '3');      // ERROR: string is not assignable to number
add(2);           // ERROR: expected 2 arguments, got 1
add(2, 3, 4);     // ERROR: expected 2 arguments, got 3
```

In plain JavaScript, all of those would run and produce odd results.

## 1.3.3 Return values and return types

`return` does two things: it **sends a value back**, and it **ends the function immediately**.

```typescript
function isAdult(age: number): boolean {
  if (age >= 18) {
    return true;
  }
  return false;
}
```

The `if` statement runs its block only when the condition is true (Lesson 1.4 covers it fully). Read it as "if the age is 18 or more, give back `true`; otherwise give back `false`".

TypeScript checks the **return type** too:

```typescript
function double(n: number): number {
  return 'hello';     // ERROR: string is not assignable to number
}
```

You can leave out the return type and TypeScript will infer it from the `return`. Many teams still write it on functions that other people call, because it works as documentation and catches mistakes close to where they happen.

## 1.3.4 `void`: functions that give nothing back

Some functions only **do** something and return nothing. Their return type is **`void`**.

```typescript
function logStep(message: string): void {
  console.log('STEP:', message);
}
```

You will see `Promise<void>` throughout Playwright code. It means "an asynchronous action that finishes without giving back a value" (async is covered in Lesson 1.9, but note the `void` part now).

## 1.3.5 Default and optional parameters

**Default value**, used when no argument is given:

```typescript
function open(path: string, timeoutMs: number = 15000): string {
  return `Opening ${path} (timeout ${timeoutMs})`;
}

open('/shop');            // timeout 15000
open('/shop', 5000);      // timeout 5000
```

**Optional parameter**, marked with `?`, which may be missing:

```typescript
function greet(name: string, title?: string): string {
  if (title) {
    return `Hello, ${title} ${name}`;
  }
  return `Hello, ${name}`;
}
```

Inside the function, `title` is `string | undefined`, so you must handle the missing case. (The `|` meaning "or" is covered in Lesson 1.5.) Rule: optional and default parameters go **last**.

## 1.3.6 Functions are values too

In JavaScript and TypeScript, a function is just another kind of value. You can store it in a variable, pass it to another function, or return it from one.

```typescript
const shout = function (text: string): string {
  return text.toUpperCase();
};

shout('hello');     // 'HELLO'
```

This idea is what makes `array.map(...)` and Playwright's `test(...)` possible.

## 1.3.7 Arrow functions

An **arrow function** is a shorter way to write a function, using `=>`:

```typescript
const add = (a: number, b: number): number => {
  return a + b;
};
```

When the body is a single expression, you can drop the braces and the word `return`:

```typescript
const add = (a: number, b: number): number => a + b;
const double = (n: number): number => n * 2;
```

With exactly one parameter whose type can be inferred, you can drop the parentheses too:

```typescript
prices.map(p => p * 2);
```

Read it as: "for each `p`, give back `p * 2`".

**Side by side** (these all do the same thing):

```typescript
function double(n: number): number { return n * 2; }     // function declaration
const double = function (n: number) { return n * 2; };    // function expression
const double = (n: number) => n * 2;                       // arrow function
```

**Which will you see in tests?** Almost entirely arrow functions, because tests pass functions to other functions.

## 1.3.8 Callbacks

A **callback** is a function you hand to another function so it can be called later. It is called "back" because the other code calls it when it is ready.

```typescript
const prices = [10, 25, 40];

const expensive = prices.filter(p => p > 20);
```

Here `p => p > 20` is the callback. `filter` calls it once per item and keeps the items for which it returns `true`.

**Why this matters for Playwright:** you will give Playwright a callback for every test. **Playwright decides when to run it**, creating a browser page first and passing it in.

## 1.3.9 Writing the type of a function

You will sometimes need to describe a function's shape, for example for a parameter that expects a callback:

```typescript
function repeat(times: number, action: (index: number) => void): void {
  for (let i = 0; i < times; i++) {
    action(i);
  }
}

repeat(3, i => console.log('Run', i));
```

`(index: number) => void` is a **function type**: "a function that takes a number and returns nothing". You will read these in Playwright's type definitions, so it helps to recognise them.

### 1.3.9a Reading function types: what the type after the colon describes

This is a common point of confusion, so it is worth spelling out.

In `name: type`, the `type` always describes **`name` itself**, not what is inside it or what it returns.

| Written as | Means |
|-----------|-------|
| `action: number` | `action` **is a number**, like `5` |
| `action: string` | `action` **is a piece of text** |
| `action: (index: number) => void` | `action` **is a function** that takes a number and returns nothing |

`action: number` and `action: (index: number) => void` are not two ways of writing the same thing. They describe **two different kinds of value**.

The pieces of `(index: number) => void`:

```text
(index: number)   =>   void
 ^^^^^^^^^^^^^         ^^^^
 what goes IN          what comes OUT
 (one number)          (nothing)
```

- `action` is **not** `void`. `action` is a **function**.
- `void` is the **return type of that function**: what you get when you call `action(...)`.
- `index` is not a variable you create. It is a **placeholder name** inside the type, saying the function takes one number.

If `action` were a number, then `action(i)` would mean "call the number 5 as if it were a function", and TypeScript reports: *This expression is not callable.* The function type is what tells TypeScript that `action` **can be called**, and what to pass in and expect back.

There are **two different `void`s** in the `repeat` line:

```typescript
function repeat(times: number, action: (index: number) => void): void {
//                                                               ^^^^   ^^^^
//                                                    action returns    repeat returns
//                                                    nothing           nothing
```

They are independent. A callback can return something else:

```typescript
function mapAll(items: number[], transform: (n: number) => number): number[] {
  const result: number[] = [];
  for (const item of items) {
    result.push(transform(item));
  }
  return result;
}

mapAll([1, 2, 3], n => n * 10);   // [10, 20, 30]
```

### 1.3.9b Who decides what `action` does?

In the definition of `repeat`, nothing says what `action` does, and that is deliberate. **The caller decides.** The definition only says "something callable will be given to me, and here is how I will call it".

```typescript
// PLACE 1: the definition (the recipe)
function repeat(times: number, action: (index: number) => void): void {
  for (let i = 0; i < times; i++) {
    action(i);
  }
}

// PLACE 2: the call (where the behaviour is decided)
repeat(3, i => console.log('Run', i));
```

| Place | Who writes it | What it knows about `action` |
|-------|---------------|------------------------------|
| Definition of `repeat` | The author of `repeat` | Only the **shape**: takes a number, returns nothing |
| The call `repeat(3, ...)` | You, the user of `repeat` | The **actual behaviour**: print "Run" and the number |

**Trace of `repeat(3, i => console.log('Run', i))`:**

1. `times` becomes `3`.
2. `action` becomes the function `i => console.log('Run', i)`.
3. Loop with `i = 0`: `action(0)` prints `Run 0`.
4. `i = 1`: prints `Run 1`.
5. `i = 2`: prints `Run 2`.
6. `i` becomes 3, which is not less than `times`, so the loop ends.

The same `repeat` works for completely different jobs:

```typescript
repeat(2, i => console.log('Visit page number', i + 1));
// prints: Visit page number 1, Visit page number 2

const visited: number[] = [];
repeat(4, i => visited.push(i * 10));
// visited is now [0, 10, 20, 30]
```

**Analogy:** hiring a courier with the instruction sheet "I will go to each of the 3 addresses. At each address I will do **the task you give me**." The sheet does not say what the task is. When you hire them (the call), you decide.

The type is a **contract**, not a description of behaviour. TypeScript rejects calls that break it:

```typescript
repeat(3, 'hello');              // ERROR: text is not a function
repeat(3, (name: string) => {}); // ERROR: this function expects text, but repeat passes a number
repeat(3, i => console.log(i));  // OK
```

### 1.3.9c A preview: how this connects to Playwright tests

Later you will write tests that look like this:

```typescript
test('shows the heading', async ({ page }) => {
  await page.goto('/');
});
```

For now, **do not try to decode all of it**. Hold onto one idea:

> `test` takes a title and a function. Playwright runs my function later and hands it a browser page.

| In the `repeat` example | In the Playwright example |
|-------------------------|---------------------------|
| `repeat` | `test` |
| `action` | the function you pass as the second argument |
| `repeat` decides **when** to call it, and passes `i` | Playwright decides **when** to run it, and passes the page |
| You decide **what it does** | You decide **what the test does** |

Details of this line, and where each piece is taught:

| Piece | What it is | Taught in |
|-------|-----------|-----------|
| `test` | Playwright's own function | Stage 2 |
| `'shows the heading'` | First argument: the title | Stage 2 |
| `async ({ page }) => { ... }` | Second argument: a **nameless arrow function** (the callback) | 1.3 (arrow function), 1.9 (`async`) |
| `async` | A **keyword**, not a name: "this function is asynchronous" | 1.9 |
| `{ page }` | **Destructuring**: the function receives one object, and `{ page }` takes the `page` property out of it | 1.6 |
| `await` | Pauses the function until an action finishes | 1.9 |

Two things worth knowing now: `async` is a **keyword** (not a function name, and the function has no name), and an `async` function always returns a **Promise**, meaning "a note that the work will finish later". Everything else is explained in its own lesson.

## 1.3.10 Scope: where a variable lives

A variable created inside a function exists **only inside it**:

```typescript
function calc(): number {
  const secret = 42;
  return secret;
}

console.log(secret);    // ERROR: cannot find name 'secret'
```

A variable created inside curly braces `{ }` (an `if`, a loop, a function) is visible only within them. Variables outside are visible inside functions, but not the other way round. This is called **scope**, and it prevents different parts of a program from interfering with each other.

## 1.3.11 Functions that call functions

Large programs are built by combining small functions:

```typescript
const fullUrl = (base: string, path: string): string => `${base}${path}`;
const shopUrl = (base: string): string => fullUrl(base, '/shop');

shopUrl('https://playground.qatools.dev');   // 'https://playground.qatools.dev/shop'
```

Small, well-named functions are easier to read and test. This idea carries into page objects later: each action on a page is a small function with a clear name.

## 1.3.12 Where you will see this in tests

```typescript
// Array helpers take callbacks
const tags = ['@smoke', '@login'];
const upper = tags.map(t => t.toUpperCase());

// Helper functions keep tests tidy
const buildUrl = (path: string): string => `https://playground.qatools.dev${path}`;
```

## Lesson 1.3 — Q&A with answers

**1. What is a function, and why use one?**
A named, reusable block of code that takes inputs and can return an output. You write it once and reuse it, which avoids repeated code and makes programs easier to read and change.

**2. What is the difference between a parameter and an argument?**
Parameters are the names in the function **definition** (`a`, `b`). Arguments are the actual values passed **when calling** it (`2`, `3`).

**3. What does `return` do?**
It sends a value back to the caller **and** ends the function immediately.

**4. What does the return type `void` mean?**
The function returns no value. It only performs an action.

**5. What does TypeScript say about each call, given `function add(a: number, b: number): number`?**
- `add(2, 3)`: fine.
- `add(2, '3')`: **error**, a string is not a number.
- `add(2)`: **error**, expected 2 arguments, got 1.
- `add(2, 3, 4)`: **error**, expected 2 arguments, got 3.

**6. How do you give a parameter a default value? How do you make it optional?**
Default: `timeoutMs: number = 15000`. Optional: add `?`, as in `title?: string`. In both cases, such parameters go last.

**7. Rewrite `function double(n: number): number { return n * 2; }` as an arrow function.**
```typescript
const double = (n: number): number => n * 2;
```

**8. What is a callback? Give an example.**
A function passed to another function so it can be called later. Example: in `prices.filter(p => p > 20)`, `p => p > 20` is the callback that `filter` calls for each item.

**9. In `repeat(times, action)`, who decides what `action` does?**
The **caller**, by passing in a function. The author of `repeat` does not know in advance. `repeat` only controls the looping.

**10. What does `(index: number) => void` describe?**
A **function type**: a function that takes one number and returns nothing.

**11. What is the difference between `action: number` and `action: (index: number) => void`?**
The first says `action` **is a number**. The second says `action` **is a function** that takes a number and returns nothing. Only the second can be called like `action(5)`.

**12. In `function repeat(times: number, action: (index: number) => void): void`, what do the two `void`s mean?**
The first is what `action` returns. The last is what `repeat` itself returns. They are independent.

**13. What is scope? What happens here?**
```typescript
function calc() { const secret = 42; }
console.log(secret);
```
Scope is where a variable is visible. `secret` exists only inside `calc`, so the last line is an error: cannot find name `secret`.

**14. Why do teams usually prefer arrow functions in tests?**
They are short, and the style matches how Playwright's `test(...)`, `describe(...)` and array helpers take callbacks. (They also differ from regular functions in how they treat `this`, which matters later with classes.)

**15. In `test('title', async ({ page }) => { ... })`, is `async` the function's name?**
No. `async` is a **keyword** marking the function as asynchronous. The function has **no name**: it is an anonymous arrow function passed as the second argument to `test`.

## Lesson 1.3 — Practice

1. Write `function square(n: number): number` and call it with `4`. Then call it with `'4'` and read the error.
2. Write `function describeUser(name: string, age?: number): string`. If `age` is given, return `"Alice (30)"`; otherwise return just `"Alice"`.
3. Rewrite your `square` as an arrow function in one line.
4. Given `const emails = ['A@x.com', 'B@y.com']`, use `.map` with an arrow function to produce all-lowercase emails.
5. Write `const buildUrl = (base: string, path: string): string => ...` and use it to build `https://playground.qatools.dev/shop`.
6. Write a function that takes a callback `(message: string) => void` and calls it with the text `'done'`. Pass `console.log` as the callback.
7. Call `repeat` three different ways so that it (a) prints, (b) fills an array, (c) prints only even numbers.

**Suggested answers**

1. `function square(n: number): number { return n * n; }`. `square('4')` is an error: string not assignable to number.
2. 
```typescript
function describeUser(name: string, age?: number): string {
  if (age !== undefined) {
    return `${name} (${age})`;
  }
  return name;
}
```
3. `const square = (n: number): number => n * n;`
4. `emails.map(e => e.toLowerCase())`
5. ``const buildUrl = (base: string, path: string): string => `${base}${path}`;``
6. 
```typescript
function finish(callback: (message: string) => void): void {
  callback('done');
}
finish(console.log);
```
7. (a) `repeat(3, i => console.log(i));` (b) `const out: number[] = []; repeat(3, i => out.push(i));` (c) `repeat(6, i => { if (i % 2 === 0) console.log(i); });`

---

# Lesson 1.4 — Decisions and loops

So far, code ran straight through, top to bottom. This lesson adds two abilities:

- **Decisions:** run different code depending on a condition.
- **Loops:** repeat code several times.

---

## Part A: Decisions

## 1.4.1 Conditions

A **condition** is anything that gives `true` or `false`.

```typescript
const age = 20;

age > 18;        // true
age === 20;      // true
age !== 20;      // false
age >= 21;       // false
age <= 20;       // true
```

| Operator | Meaning |
|----------|---------|
| `===` | equal to |
| `!==` | not equal to |
| `>` / `<` | greater than / less than |
| `>=` / `<=` | greater than or equal / less than or equal |
| `&&` | AND (both true) |
| `\|\|` | OR (at least one true) |
| `!` | NOT (flips true and false) |

## 1.4.2 `if`

```typescript
const attempts = 3;

if (attempts > 2) {
  console.log('Too many attempts');
}
```

Read it as: "if the condition in parentheses is true, run the code in the braces. Otherwise skip it."

## 1.4.3 `else` and `else if`

```typescript
const score = 72;

if (score >= 90) {
  console.log('Grade A');
} else if (score >= 70) {
  console.log('Grade B');
} else {
  console.log('Grade C');
}
```

How it works:

1. Checks `score >= 90`. If true, runs that block and **skips the rest**.
2. If not, checks `score >= 70`.
3. If none match, runs the `else` block.

Only **one** block ever runs. Order matters: `score >= 70` would also be true for 95, but the first check catches it first.

## 1.4.4 Combining conditions

```typescript
const isCi = true;
const isSmoke = false;

if (isCi && isSmoke) {
  console.log('CI smoke run');
}

if (isCi || isSmoke) {
  console.log('At least one is true');
}

if (!isSmoke) {
  console.log('Not a smoke run');
}
```

Use parentheses for clarity when mixing `&&` and `||`:

```typescript
if ((isCi && isSmoke) || attempts > 5) { ... }
```

## 1.4.5 Truthy and falsy

`if` does not require a real boolean. JavaScript converts any value into `true` or `false` for you. Values that count as **false** are called **falsy**. Everything else is **truthy**.

**The falsy values (memorize these six):**

| Value | Notes |
|-------|-------|
| `false` | |
| `0` | the number zero |
| `''` | an empty string |
| `null` | "no value" (covered in a later lesson) |
| `undefined` | "nothing here" |
| `NaN` | "not a number", from broken maths |

Everything else is truthy, including `'0'`, `'false'`, `[]` (an empty array) and `{}` (an empty object).

```typescript
const title = '';
if (title) {
  console.log('Has a title');
} else {
  console.log('No title');     // runs, because '' is falsy
}
```

**A trap:** `0` is falsy, which can cause bugs:

```typescript
const count = 0;
if (count) {
  console.log('Has items');    // does NOT run, even though 0 is a valid count
}
```

When you mean "is it missing?", be explicit: `if (count !== undefined)`. Interviewers like this trap.

## 1.4.6 The ternary operator `? :`

A short form of `if/else` that produces a value:

```typescript
const age = 20;
const label = age >= 18 ? 'adult' : 'minor';
```

Read it as: *condition* `?` *value if true* `:` *value if false*. It is good for simple choices. For anything long or nested, use a normal `if`, because nested ternaries are hard to read.

You will see this in the Playwright config: `retries: process.env.CI ? 2 : 0`. It means "if `process.env.CI` is truthy use `2`, otherwise `0`".

## 1.4.7 `switch`

When you compare one value against many fixed options, `switch` is tidier than a long chain of `else if`:

```typescript
const env = 'stage';

switch (env) {
  case 'local':
    console.log('http://localhost:3000');
    break;
  case 'stage':
    console.log('https://stage.example.com');
    break;
  case 'prod':
    console.log('https://example.com');
    break;
  default:
    console.log('Unknown environment');
}
```

Key points:

- Each `case` is compared with `===`.
- **`break` is essential.** Without it, execution "falls through" and keeps running the following cases.
- `default` runs if nothing matched.

## 1.4.8 `if` with `return` (early exit)

A common, readable style: handle the unusual cases first and leave early.

```typescript
function describeAge(age: number): string {
  if (age < 0) {
    return 'invalid';
  }
  if (age < 18) {
    return 'minor';
  }
  return 'adult';
}
```

Each `return` ends the function immediately, so no `else` is needed. This is called a **guard clause**, and it keeps code flat and readable.

---

## Part B: Loops

## 1.4.9 Why loops?

When the same code must run many times, such as once per user in a list, a loop avoids copy-paste.

## 1.4.10 `for...of`: loop over the items of an array

```typescript
const pages = ['/', '/shop', '/clinic'];

for (const path of pages) {
  console.log('Visiting', path);
}
```

Use this one most of the time. It is the clearest way to say "do this for each item".

## 1.4.11 The classic `for` loop

```typescript
for (let i = 0; i < 3; i++) {
  console.log('Pass', i);
}
```

Three parts inside the parentheses, separated by semicolons:

| Part | Runs | Meaning |
|------|------|---------|
| `let i = 0` | once, at the start | create the counter |
| `i < 3` | before every pass | keep going while this is true |
| `i++` | after every pass | add 1 to `i` |

`i++` is shorthand for `i = i + 1`. This prints `Pass 0`, `Pass 1`, `Pass 2`. Use it when you need the **number** of the pass, or to count a fixed number of times. You use `let` here because `i` changes on every pass.

## 1.4.12 `while`

Repeats while a condition stays true:

```typescript
let attempts = 0;

while (attempts < 3) {
  console.log('Attempt', attempts);
  attempts++;
}
```

**Danger: infinite loops.** If the condition never becomes false (for example, you forget `attempts++`), the program never stops. Always make sure something inside the loop moves it toward finishing.

## 1.4.13 `break` and `continue`

- **`break`** leaves the loop completely.
- **`continue`** skips the rest of this pass and goes on to the next.

```typescript
const pages = ['/', '/broken', '/shop'];

for (const path of pages) {
  if (path === '/broken') {
    continue;                // skip this one
  }
  if (path === '/clinic') {
    break;                   // stop everything
  }
  console.log('Visiting', path);
}
// prints: Visiting /   and   Visiting /shop
```

## 1.4.14 Looping through an object's keys (a brief note)

```typescript
const timeouts = { action: 15000, navigation: 30000 };

for (const key of Object.keys(timeouts)) {
  console.log(key);          // action, then navigation
}
```

`Object.keys(...)` gives an array of the property names, so you can use `for...of` on it. There is also `for...in`, which does something similar, but it has surprises, so teams usually prefer `Object.keys`, `Object.values` or `Object.entries`.

## 1.4.15 Array methods vs loops

You met `map`, `filter` and `find` in Lesson 1.2. Now you can see how they relate to loops:

```typescript
const prices = [10, 25, 40];

// With a loop
const expensive: number[] = [];
for (const p of prices) {
  if (p > 20) {
    expensive.push(p);
  }
}

// With filter (same result, shorter)
const expensive2 = prices.filter(p => p > 20);
```

Both are fine. `filter` and `map` are short and common for transforming data. Loops are better when you need `break`, `continue`, or step-by-step control.

## 1.4.16 Scope in blocks (recap)

Variables declared inside `{ }` (an `if`, a loop) exist only inside it:

```typescript
if (true) {
  const message = 'hi';
}
console.log(message);   // ERROR: cannot find name 'message'
```

## 1.4.17 What you can now read in the Playwright config

In `playwright.config.ts`, you can already explain these without Playwright knowledge:

- `forbidOnly: !!process.env.CI`: the `!` flips truthy/falsy, and `!!` turns any value into a real `true` or `false`. So this means "true if `CI` is set".
- `retries: process.env.CI ? 2 : 0`: a ternary.
- `workers: process.env.CI ? 2 : undefined`: the same, with `undefined` as the "not set" option.

What each option **does** to Playwright's behaviour is for Stage 2.

## Lesson 1.4 — Q&A with answers

**1. What does `else if` do, and what happens when several conditions are true?**
It adds another condition to check if the earlier ones were false. Only the **first** matching block runs; the rest are skipped. So order matters.

**2. What is the difference between `=`, `==` and `===`?**
`=` assigns a value. `===` compares two values strictly (no type conversion). `==` compares with type conversion, which behaves surprisingly, so teams avoid it.

**3. List the six falsy values.**
`false`, `0`, `''` (empty string), `null`, `undefined`, `NaN`.

**4. Will this print anything? Why is it a problem?**
```typescript
const count = 0;
if (count) { console.log('Has items'); }
```
No. `0` is falsy, so the block is skipped even though `0` is a valid count. To test "is it missing?", use an explicit check such as `count !== undefined`.

**5. Rewrite as a ternary: `if (isCi) { retries = 2; } else { retries = 0; }`**
```typescript
const retries = isCi ? 2 : 0;
```

**6. What does `process.env.CI ? 2 : 0` mean?**
"If `process.env.CI` is truthy, use `2`; otherwise use `0`." In the config, it means retry failed tests twice on CI and never locally.

**7. In a `switch`, what happens if you forget `break`?**
Execution falls through into the next `case` and keeps running until a `break` or the end. This is a classic bug.

**8. What is a guard clause?**
An early `return` that handles an unusual case at the top of a function, so the rest of the code does not need to be nested in `else` blocks. It keeps code flat and readable.

**9. When would you use `for...of` and when the classic `for`?**
`for...of` when you want each **item** of an array. The classic `for` when you need the **index number** or must repeat a fixed number of times.

**10. What is an infinite loop, and how do you avoid one?**
A loop whose condition never becomes false, so it never stops. Make sure something inside the loop (like `attempts++`) moves the condition toward false.

**11. What do `break` and `continue` do?**
`break` exits the loop entirely. `continue` skips the rest of the current pass and starts the next one.

**12. What does this print?**
```typescript
for (let i = 0; i < 4; i++) {
  if (i === 1) continue;
  if (i === 3) break;
  console.log(i);
}
```
`0` and `2`. When `i` is 1 it skips; when `i` is 3 it stops before printing.

**13. Why is `const` allowed in `for (const path of pages)`, but not in the classic `for (const i = 0; ...; i++)`?**
In `for...of`, each pass creates a **new** `path`, so nothing is reassigned. In the classic `for`, `i++` reassigns `i` on each pass, so it must be `let`.

## Lesson 1.4 — Practice

1. Write `function grade(score: number): string` that returns `'A'` for 90 and above, `'B'` for 70 to 89, otherwise `'C'`. Test it with 95, 72 and 40.
2. Write `function isEmpty(text: string): boolean` using a truthiness check. Try it with `''` and `'hello'`.
3. Use a ternary to set `const mode` to `'headless'` when `isCi` is true, otherwise `'headed'`.
4. Use `switch` on `const browser = 'firefox'` to log a different message for `'chromium'`, `'firefox'` and `'webkit'`, with a `default` for anything else. Then remove a `break` and see what changes.
5. With `const users = ['alice', 'bob', 'carol']`, use `for...of` to print each name. Then use the classic `for` to print each name with its number, like `1: alice`.
6. Using a `while` loop, print the numbers 1 to 5. Then change it to stop at 3 using `break`.
7. Given `const nums = [3, 8, 12, 5]`, build a new array of numbers over 4 with a loop, then again with `filter`.

**Suggested answers**

1. 
```typescript
function grade(score: number): string {
  if (score >= 90) return 'A';
  if (score >= 70) return 'B';
  return 'C';
}
```
2. `const isEmpty = (text: string): boolean => !text;`
3. `const mode = isCi ? 'headless' : 'headed';`
4. Without `break`, after a matching case the next cases also run.
5. 
```typescript
for (const name of users) { console.log(name); }
for (let i = 0; i < users.length; i++) { console.log(`${i + 1}: ${users[i]}`); }
```
6. 
```typescript
let n = 1;
while (n <= 5) { console.log(n); n++; }
// with break at 3:
let m = 1;
while (m <= 5) { if (m === 3) break; console.log(m); m++; }
```
7. 
```typescript
const big: number[] = [];
for (const n of nums) { if (n > 4) big.push(n); }
const big2 = nums.filter(n => n > 4);
```

---

# Stage 1 Part 2 — Mixed review (interview style)

Try answering aloud before reading the answers.

**1. What is a callback, and why does Playwright rely on them?**
A function passed to another function to be called later. Playwright's `test(title, callback)` takes your function and runs it when it is ready, passing in a browser page. You provide the behaviour; Playwright controls the timing.

**2. Explain `action: (index: number) => void` to someone who has never seen it.**
`action` is a function. It takes one number and returns nothing. The caller decides what it does; the function that receives it only calls it with a number.

**3. What is wrong with `if (count)` when `count` can legitimately be 0?**
`0` is falsy, so the check treats a valid count as missing. Compare explicitly: `count !== undefined`.

**4. Explain `retries: process.env.CI ? 2 : 0` in plain English.**
If the `CI` environment variable is set, use 2 retries; otherwise use 0.

**5. When would you pick `filter` over a `for` loop?**
When you just want a new array of the items that pass a test. It is short and readable. Use a loop when you need `break`, `continue`, an index, or more complicated step-by-step control.

**6. What is the difference between a parameter and an argument?**
Parameters are the names in the definition. Arguments are the values passed in at the call.

**7. What does `void` mean as a return type?**
The function does not return a value.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Argument** | The actual value passed to a function when calling it |
| **Arrow function** | A short function written with `=>` |
| **`break`** | Exits a loop or `switch` immediately |
| **Callback** | A function passed to another function to be called later |
| **Condition** | An expression that gives `true` or `false` |
| **`continue`** | Skips the rest of this loop pass |
| **Falsy** | A value treated as false by `if`: `false`, `0`, `''`, `null`, `undefined`, `NaN` |
| **Function** | A named, reusable block of code with inputs and an output |
| **Function type** | A description of a function's inputs and output, like `(n: number) => void` |
| **Guard clause** | An early `return` for an unusual case at the top of a function |
| **Infinite loop** | A loop that never stops because its condition never becomes false |
| **Loop** | Code that repeats |
| **Parameter** | A named input in a function definition |
| **Return type** | The kind of value a function gives back |
| **Scope** | The area of code where a variable is visible |
| **Ternary** | The `condition ? a : b` shorthand |
| **Truthy** | A value treated as true by `if` (everything not falsy) |
| **`void`** | A return type meaning "returns nothing" |

---

# Stage 1 topic map (lesson order)

| Lesson | Topic | Status |
|--------|-------|--------|
| 1.1 | Variables, `const`/`let`, basic types, inference | Done (Part 1 PDF) |
| 1.2 | Arrays, objects, interfaces, optional, `readonly` | Done (Part 1 PDF) |
| 1.3 | Functions, arrow functions, callbacks, scope | Done (this PDF) |
| 1.4 | Decisions and loops | Done (this PDF) |
| 1.5 | Union types, literal types, `type` aliases, enums vs unions | Next |
| 1.6 | Destructuring, spread `...`, rest, optional chaining `?.`, `??` | |
| 1.7 | `null` and `undefined`, strict mode, narrowing basics | |
| 1.8 | **`any` vs `unknown`**, type narrowing in depth, `as` assertions | |
| 1.9 | **Promises, `async`/`await`**, missing `await`, `try`/`catch` | |
| 1.10 | Modules: `import`/`export`, default vs named | |
| 1.11 | Classes: `constructor`, `public`/`private`/`protected`, `readonly` fields | |
| 1.12 | `extends`, `super`, `abstract`, `implements` | |
| 1.13 | Generics (practical) | |
| 1.14 | `interface` vs `type` in depth, utility types | |
| 1.15 | Working with data: JSON, `process.env`, string and array methods in depth | |
| 1.16 | `tsconfig.json`, `@types/node`, linting and formatting awareness | |

**Note on cross-references:** the Part 1 PDF mentions lesson numbers like "Lesson 1.7" for functions and "Lesson 1.16" for `undefined`. Those were numbers from an earlier plan. Use this topic map to find each topic: functions are 1.3, `null`/`undefined` is 1.7.

---

*End of Stage 1, Part 2. Next: Lesson 1.5 — Union types and literal types.*