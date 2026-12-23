# Stage 1, Part 3 — TypeScript from Zero: Union Types, Destructuring, Spread and Optional Chaining

**Audience:** Someone who knows nothing about TypeScript or Playwright yet.
**Goal:** Describe flexible values with union and literal types, and use the shortcuts (destructuring, spread, `?.`, `??`) that appear in almost every Playwright file.

**Lessons in this document**

| Lesson | Topic |
|--------|-------|
| 1.5 | Union types, literal types, type aliases, narrowing intro, enums vs unions, `as const` |
| 1.6 | Destructuring, spread and rest, optional chaining `?.`, nullish coalescing `??` |

Earlier parts: Part 1 (Lessons 1.1 and 1.2) and Part 2 (Lessons 1.3 and 1.4) are separate PDFs. **Practise in** the [TypeScript Playground](https://www.typescriptlang.org/play). Every lesson ends with **Q&A with answers** and **practice with suggested answers**. A **glossary** is at the end.

---

# Lesson 1.5 — Union types and literal types

In Lesson 1.1 you learned that every value has a type, such as `string`, `number` or `boolean`. Real data is often more flexible: a value might be a number **or** text, or it might be limited to a few exact choices like `'local'`, `'stage'` or `'prod'`. This lesson covers how TypeScript describes that.

## 1.5.1 Union types: "this or that"

A **union type** says a value can be one of several types. You write it with a vertical bar `|`, read as "or".

```typescript
let id: string | number;

id = 42;          // fine
id = 'abc-123';   // fine
id = true;        // ERROR: boolean is not in the union
```

`string | number` means "either a string or a number, and nothing else".

You can use a union anywhere a type goes:

```typescript
function printId(id: string | number): void {
  console.log('ID:', id);
}

printId(7);
printId('A7');
```

You can also have more than two options:

```typescript
let value: string | number | boolean;
```

## 1.5.2 Using a union value: the problem

With a union, TypeScript only lets you do things that are safe for **every** option:

```typescript
function shout(id: string | number): string {
  return id.toUpperCase();    // ERROR: toUpperCase does not exist on type number
}
```

`toUpperCase` works on strings, not numbers. Since `id` might be a number, TypeScript refuses. This is helpful: it stops you from crashing when the value turns out to be a number.

## 1.5.3 Narrowing: checking which one it is

To use the string-only action, first check which type you have. Inside the check, TypeScript **narrows** the type to just that option.

```typescript
function shout(id: string | number): string {
  if (typeof id === 'string') {
    return id.toUpperCase();    // here id is known to be a string
  }
  return String(id);            // here id must be a number
}
```

- `typeof id === 'string'` asks "is this a string?".
- Inside the `if`, TypeScript treats `id` as `string`.
- After the `if`, only `number` is left, so it treats `id` as `number`.

**Narrowing** is one of TypeScript's most important ideas. It is covered fully in Lessons 1.7 and 1.8. For now, remember: *a union forces you to check before you use.*

## 1.5.4 Literal types: exact values as types

A **literal type** is a type that allows exactly one specific value.

```typescript
let mode: 'smoke';
mode = 'smoke';        // fine
mode = 'regression';   // ERROR: only 'smoke' is allowed
```

On its own this seems useless. Combined with unions, it is very powerful.

## 1.5.5 Unions of literals: a fixed list of choices

```typescript
type Environment = 'local' | 'stage' | 'prod';

let env: Environment = 'stage';
env = 'prod';      // fine
env = 'dev';       // ERROR: 'dev' is not one of the three
```

TypeScript only accepts one of the three exact strings. A typo is caught immediately:

```typescript
env = 'stagging';  // ERROR: caught before running
```

In plain JavaScript, that typo would silently pass and might break a test or point it at the wrong environment.

Another example, which looks like Playwright browser names:

```typescript
type BrowserName = 'chromium' | 'firefox' | 'webkit';

function launch(browser: BrowserName): void {
  console.log('Launching', browser);
}

launch('firefox');   // fine
launch('safari');    // ERROR
```

Your editor will also **autocomplete** the allowed values. This is one of the biggest day-to-day benefits.

## 1.5.6 Type aliases: giving a type a name

In the examples above, `type Environment = ...` is a **type alias**: a name for a type. You can alias any type, not just unions.

```typescript
type Email = string;
type Timeout = number;
type Id = string | number;
type Env = 'local' | 'stage' | 'prod';
```

An alias does not create a new kind of value. It just gives the type a readable name you can reuse.

You can alias object shapes too (compare with `interface` from Lesson 1.2):

```typescript
type ShopUser = {
  email: string;
  password: string;
};
```

For plain objects, `interface` and `type` do almost the same job. Lesson 1.14 compares them in depth. The key difference to remember now: **unions can only be written with `type`**, not with `interface`.

## 1.5.7 Why `const` matters here (callback to Lesson 1.1)

Remember this from Lesson 1.1:

```typescript
const mode = 'smoke';   // type is exactly 'smoke'
let mode2 = 'smoke';    // type is string
```

This matters with unions of literals:

```typescript
type Env = 'local' | 'stage' | 'prod';

const a = 'stage';
const envA: Env = a;         // fine: a is exactly 'stage'

let b = 'stage';
const envB: Env = b;         // ERROR: b is type string, which might be anything
```

With `let`, TypeScript widens the type to `string`, because the value could change to any text. With `const`, it keeps the exact value. This surprises many people, and it is a good interview detail.

## 1.5.8 Unions inside objects and arrays

```typescript
interface TestCase {
  title: string;
  tag: 'smoke' | 'regression';     // only these two
  retries?: number;
}

const test1: TestCase = { title: 'Login works', tag: 'smoke' };
const test2: TestCase = { title: 'Typo', tag: 'smok' };   // ERROR
```

Arrays of unions:

```typescript
const values: (string | number)[] = [1, 'two', 3];
```

The parentheses matter: `(string | number)[]` is an array whose items can be strings or numbers. Without them, `string | number[]` would mean "a string, or an array of numbers".

## 1.5.9 Discriminated unions (a first look)

A very common pattern: a union of objects where one property tells you which kind it is.

```typescript
type Result =
  | { status: 'ok'; data: string }
  | { status: 'error'; message: string };

function show(result: Result): string {
  if (result.status === 'ok') {
    return result.data;        // TypeScript knows 'data' exists here
  }
  return result.message;       // and 'message' exists here
}
```

The property `status` is called the **discriminant**. Checking it narrows the type to one of the two shapes. You will see this pattern with API responses and test results. It gets deeper treatment in Lesson 1.8.

## 1.5.10 Intersection types: "this and that" (brief)

The opposite of a union. `&` means a value must satisfy **both** types:

```typescript
type HasName = { name: string };
type HasAge = { age: number };
type Person = HasName & HasAge;

const p: Person = { name: 'Alice', age: 30 };   // needs both
```

You will see `&` occasionally in library types. You rarely write it yourself in tests.

## 1.5.11 `enum` vs a union of strings

TypeScript has another way to define a fixed set of choices, called an **enum**:

```typescript
enum Env {
  Local = 'local',
  Stage = 'stage',
  Prod = 'prod',
}

let env: Env = Env.Stage;
```

Compare it with the union:

```typescript
type Env = 'local' | 'stage' | 'prod';
let env: Env = 'stage';
```

| | Union of strings | `enum` |
|---|------------------|--------|
| Written as | `'a' \| 'b'` | `enum E { A = 'a', B = 'b' }` |
| Exists at run time? | No, types are erased | Yes, becomes real JavaScript code |
| Usage | Plain strings: `'stage'` | Through the name: `Env.Stage` |
| Typical in tests | Very common | Seen in some teams and older code |
| Autocomplete | Yes | Yes |

**What to say in an interview:** both work. Many modern TypeScript teams prefer **string unions** because they are simpler, produce no extra code, and work naturally with plain strings and JSON. You should still be able to read and write enums, since older or larger codebases use them.

A small rule: if you use enums, prefer **string enums** (`Local = 'local'`) over numeric ones, because string values are readable in logs and reports.

## 1.5.12 `as const`: keeping values exact (a first look)

When you create an object or array, TypeScript widens its values (for example, `'smoke'` becomes `string`). `as const` tells TypeScript to keep them exact and read-only:

```typescript
const tags = ['smoke', 'regression'] as const;
// type is readonly ['smoke', 'regression'], not string[]

type Tag = typeof tags[number];
// Tag is 'smoke' | 'regression'
```

This is a handy way to build one list and derive a union type from it, so the two never get out of sync. The syntax `typeof tags[number]` looks odd now. You do not need to master it yet. Just know that `as const` exists and why it is used.

## 1.5.13 Where you will see this in tests

```typescript
type Environment = 'local' | 'stage' | 'prod';

const baseUrls: Record<Environment, string> = {
  local: 'http://localhost:3000',
  stage: 'https://stage.example.com',
  prod: 'https://example.com',
};
```

(`Record<Environment, string>` means "an object that has one string property for each environment name". It is a utility type from Lesson 1.14. Treat it as a fixed phrase for now.)

In Playwright itself:

- Browser names like `'chromium'`, `'firefox'`, `'webkit'`.
- Option values like `trace: 'on-first-retry'` or `screenshot: 'only-on-failure'`.

Those option values are **unions of literals**, which is why your editor can autocomplete them and warn about a typo.

## Lesson 1.5 — Q&A with answers

**1. What is a union type? How do you write one?**
A type that allows a value to be one of several types. You write it with `|`, for example `string | number`.

**2. Why does this give an error?**
```typescript
function shout(id: string | number) { return id.toUpperCase(); }
```
`id` might be a number, and numbers have no `toUpperCase`. TypeScript only allows actions that are safe for **every** type in the union.

**3. What is narrowing? Give an example.**
Checking which type a value really is, so TypeScript treats it as that type inside the check. Example: `if (typeof id === 'string') { id.toUpperCase(); }`. Inside the `if`, `id` is known to be a string.

**4. What is a literal type?**
A type that allows exactly one specific value, like `'smoke'` or `42`.

**5. How would you define a type that only allows `'local'`, `'stage'` or `'prod'`? What happens with `'dev'`?**
```typescript
type Environment = 'local' | 'stage' | 'prod';
```
`'dev'` is an error, because it is not one of the three allowed values. TypeScript also catches typos like `'stagging'`.

**6. What is a type alias?**
A name for a type, created with the `type` keyword, such as `type Id = string | number`. It makes a type reusable and readable. It does not create a new kind of value.

**7. Why is this an error?**
```typescript
type Env = 'local' | 'stage' | 'prod';
let b = 'stage';
const envB: Env = b;
```
`let b` is widened to type `string`, because it could later be changed to any text, and `string` is not assignable to `Env`. With `const b = 'stage'` it would work, because the type stays exactly `'stage'`.

**8. What is the difference between `(string | number)[]` and `string | number[]`?**
The first is an array whose items can each be a string or a number. The second is either a single string, or an array of numbers.

**9. What is a discriminated union?**
A union of object types that share a property (the discriminant, like `status`) with different literal values. Checking that property narrows the type to one specific shape.

**10. What is the difference between `|` and `&`?**
`|` means "one of these types" (union). `&` means "both of these types at once" (intersection).

**11. Compare an `enum` with a union of strings.**
Both define a fixed set of choices. A union is only a type: it disappears at run time and you use plain strings. An enum creates real code and you access values through its name (`Env.Stage`). Many modern teams prefer string unions for simplicity, but you should be able to read enums.

**12. Which can only be written with `type`, not `interface`: a union or an object shape?**
A **union**. Both `type` and `interface` can describe object shapes.

**13. Why does `trace: 'on-first-retry'` in the Playwright config get autocomplete and typo warnings?**
Because the option's type is a union of literal strings, so the editor knows the exact allowed values and can suggest them or flag anything else.

**14. What does `as const` do?**
It tells TypeScript to keep the exact values and make them read-only, instead of widening them. For example, `['smoke', 'regression'] as const` keeps the exact words, so you can derive a union type from the list.

## Lesson 1.5 — Practice

1. Define `type Browser = 'chromium' | 'firefox' | 'webkit'`. Write `function open(browser: Browser): string` and call it with `'firefox'` and then `'safari'`. Read the error.
2. Write `function describe(value: string | number): string`. If it is a string, return it in uppercase. If it is a number, return it with two decimal places (`value.toFixed(2)`). Use `typeof`.
3. Define `type Env = 'local' | 'stage' | 'prod'`. Create `const a = 'stage'` and `let b = 'stage'`. Try to assign each to a variable of type `Env`. Explain the difference.
4. Define an interface `TestCase` with `title: string` and `tag: 'smoke' | 'regression'`. Create one valid and one invalid object.
5. Write a discriminated union `Result` with `status: 'ok'` (has `data: string`) and `status: 'error'` (has `message: string`). Write `show(result)` that returns the right text.
6. Rewrite your `Env` union as a string `enum`. Then write a one-line comment on which you prefer and why.
7. Use `as const` on `['smoke', 'regression']` and derive the `Tag` type from it.

**Suggested answers**

1. `open('safari')` is an error: the argument is not assignable to the union.
2. 
```typescript
function describe(value: string | number): string {
  if (typeof value === 'string') {
    return value.toUpperCase();
  }
  return value.toFixed(2);
}
```
3. `const a` keeps the exact type `'stage'`, so it is assignable to `Env`. `let b` is widened to `string`, so assigning it to `Env` is an error.
4. `{ title: 'x', tag: 'smoke' }` is valid. `{ title: 'x', tag: 'smok' }` is an error.
5. 
```typescript
type Result =
  | { status: 'ok'; data: string }
  | { status: 'error'; message: string };

function show(result: Result): string {
  if (result.status === 'ok') return result.data;
  return result.message;
}
```
6. `enum Env { Local = 'local', Stage = 'stage', Prod = 'prod' }`. Many teams prefer the union for simplicity.
7. 
```typescript
const tags = ['smoke', 'regression'] as const;
type Tag = typeof tags[number];
```

**Where this shows up in the config file:** options like `trace: 'on-first-retry'` and `screenshot: 'only-on-failure'` take unions of exact strings. You can now explain why the editor autocompletes them and rejects typos.

---

# Lesson 1.6 — Destructuring, spread, rest and optional chaining

This lesson unlocks the `{ page }` that appears in every Playwright test, and the `...devices['Desktop Chrome']` line in the config file. Both are small shortcuts for working with objects and arrays.

---

## Part A: Destructuring

## 1.6.1 The problem destructuring solves

Say you have an object and want to use some of its properties:

```typescript
const user = { email: 'demo@qatools.dev', password: 'secret', age: 30 };

const email = user.email;
const password = user.password;
```

That works, but repeating `user.` gets tedious. **Destructuring** is a shortcut that pulls properties out into variables in one line.

## 1.6.2 Object destructuring

```typescript
const { email, password } = user;

console.log(email);      // 'demo@qatools.dev'
console.log(password);   // 'secret'
```

Read the left side as: "from `user`, take the properties named `email` and `password`, and create variables with those names."

Important points:

- The curly braces are **not** an object here. On the left of `=`, `{ email, password }` is a **pattern** that says what to pull out.
- The names must **match the property names** in the object.
- Properties you do not list are simply left alone (`age` is ignored here).

It is exactly equivalent to:

```typescript
const email = user.email;
const password = user.password;
```

## 1.6.3 Renaming while destructuring

If you want a different variable name, use a colon:

```typescript
const { email: userEmail } = user;

console.log(userEmail);   // 'demo@qatools.dev'
```

Read it as "take `email` from `user` and call it `userEmail`". Careful: here the colon means "rename to", and it is **not** a type annotation. This confuses many beginners.

## 1.6.4 Default values

If the property might be missing, give a fallback with `=`:

```typescript
const { title = 'Untitled' } = { };    // title is 'Untitled'
const { age = 18 } = { age: 25 };      // age is 25
```

The default applies only when the property is `undefined` (missing). It does not apply for values like `0` or `''`.

## 1.6.5 Nested destructuring

```typescript
const config = { timeouts: { action: 15000, navigation: 30000 } };

const { timeouts: { action, navigation } } = config;

console.log(action);       // 15000
console.log(navigation);   // 30000
```

It works, but deeply nested patterns get hard to read. Use it sparingly.

## 1.6.6 Array destructuring

Arrays use square brackets, and position matters instead of names:

```typescript
const pages = ['/', '/shop', '/clinic'];

const [first, second] = pages;

console.log(first);    // '/'
console.log(second);   // '/shop'
```

Skip an item with a blank comma:

```typescript
const [, , third] = pages;    // third is '/clinic'
```

Objects are more common than arrays in Playwright tests.

## 1.6.7 Destructuring in function parameters

This is the form you meet most. A function can destructure its parameter directly:

```typescript
function showUser({ email, password }: { email: string; password: string }): string {
  return `${email} / ${password}`;
}

showUser({ email: 'a@b.com', password: 'x' });
```

The function receives **one object** and pulls out `email` and `password` straight away. It is the same as:

```typescript
function showUser(user: { email: string; password: string }): string {
  const { email, password } = user;
  return `${email} / ${password}`;
}
```

The long inline type is noisy, so teams usually name it with an interface:

```typescript
interface Credentials {
  email: string;
  password: string;
}

const showUser = ({ email, password }: Credentials): string => `${email} / ${password}`;
```

### Why this is the key to `{ page }`

In Lesson 1.3 you saw this shape:

```typescript
test('title', async ({ page }) => { ... });
```

The function in the second argument is an arrow function with **one parameter**. That parameter is an **object** that Playwright creates, containing things like `page`, `context` and `browser`. The `{ page }` is a destructuring pattern:

```text
async ({ page }) => { ... }
        ^^^^^^^^
        "the function receives one object; take its property called page
         and give it to me as a variable named page"
```

It means exactly the same as:

```typescript
async (fixtures) => {
  const page = fixtures.page;
  ...
}
```

Playwright's object has several properties. Destructuring means you only ask for the ones you need, such as `{ page }` or `{ page, context }`. The `async` and `await` parts are for Lesson 1.9, but `{ page }` should no longer look mysterious.

---

## Part B: Spread and rest (`...`)

The three dots `...` do two related but opposite jobs, depending on where they appear.

## 1.6.8 Spread: "unpack these items here"

**Spread with arrays:**

```typescript
const smoke = ['@smoke', '@login'];
const all = [...smoke, '@regression'];

console.log(all);   // ['@smoke', '@login', '@regression']
```

`...smoke` unpacks each item of `smoke` into the new array. This also gives a quick way to **copy** an array:

```typescript
const copy = [...smoke];
```

**Spread with objects:**

```typescript
const defaults = { timeout: 15000, retries: 0 };
const custom = { ...defaults, retries: 2 };

console.log(custom);   // { timeout: 15000, retries: 2 }
```

`...defaults` copies all properties of `defaults`. Then `retries: 2` overrides the copied `retries`.

**Order matters.** Later properties win:

```typescript
const a = { ...defaults, retries: 2 };   // retries is 2
const b = { retries: 2, ...defaults };   // retries is 0, because defaults came last
```

This "start from a base, then override a few things" pattern is very common in configs and test data.

**Spread makes a shallow copy.** Nested objects are still shared:

```typescript
const original = { settings: { debug: false } };
const copy = { ...original };
copy.settings.debug = true;
console.log(original.settings.debug);   // true, because the inner object is shared
```

This detail comes up in interviews and causes real bugs.

## 1.6.9 Rest: "gather the remaining items"

The same `...` on the **left** side of destructuring, or in a parameter list, collects what is left over.

```typescript
const [first, ...others] = ['a', 'b', 'c', 'd'];
console.log(first);    // 'a'
console.log(others);   // ['b', 'c', 'd']

const { email, ...rest } = { email: 'a@b.com', password: 'x', age: 30 };
console.log(rest);     // { password: 'x', age: 30 }
```

In function parameters, rest collects all extra arguments into an array:

```typescript
function sum(...numbers: number[]): number {
  let total = 0;
  for (const n of numbers) {
    total += n;
  }
  return total;
}

sum(1, 2, 3, 4);   // 10
```

(`total += n` is shorthand for `total = total + n`.)

## 1.6.10 Spread vs rest at a glance

| | Where | Meaning |
|---|-------|---------|
| **Spread** | On the right, when building a value | "Unpack these items here" |
| **Rest** | On the left of destructuring, or in a parameter list | "Gather the remaining items into one" |

Same three dots, opposite directions: spread **expands**, rest **collects**.

## 1.6.11 What `...devices['Desktop Chrome']` means in your config

In your config file there is this setting:

```typescript
projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }]
```

Now you can read it:

- `devices` is an object that Playwright provides, holding ready-made settings for many devices.
- `devices['Desktop Chrome']` looks up the entry named `'Desktop Chrome'` (this bracket form works when a name has spaces).
- That entry is an object of settings (screen size, browser identity, and so on).
- `{ ...devices['Desktop Chrome'] }` **spreads** those settings into a new object. Any extra settings you wrote after the spread would override them.

So the whole thing means: "use all the standard Desktop Chrome settings." What those settings do is for Stage 2.

---

## Part C: Optional chaining and nullish coalescing

These two operators handle values that might be missing. (`null` and `undefined` are covered fully in Lesson 1.7. Here, treat both as "nothing here".)

## 1.6.12 The problem: reading something that might not exist

```typescript
interface User {
  name: string;
  address?: { city: string };    // address is optional
}

const user: User = { name: 'Alice' };

console.log(user.address.city);   // ERROR in TypeScript, and a crash in plain JavaScript
```

If `address` is missing, then `user.address.city` tries to read `city` of "nothing". In JavaScript this crashes with *Cannot read properties of undefined*. This is one of the most common runtime errors, and TypeScript warns you before it happens.

## 1.6.13 Optional chaining `?.`

Put `?.` where something might be missing. If it is missing, the whole expression gives `undefined` instead of crashing:

```typescript
console.log(user.address?.city);   // undefined, with no crash
```

Read `?.` as "if what is on the left exists, go on; otherwise stop and give `undefined`."

It also works with arrays and function calls:

```typescript
const first = list?.[0];            // safe index
const result = callback?.();        // call it only if it exists
```

## 1.6.14 Nullish coalescing `??`

`??` gives a fallback when the left side is `undefined` or `null`:

```typescript
const city = user.address?.city ?? 'Unknown';
console.log(city);   // 'Unknown'
```

Read it as: "use the left value, unless it is missing, in which case use the right one."

## 1.6.15 `??` vs `||`: an important difference

In Lesson 1.4 you saw `||` and falsy values. `||` replaces **any falsy** value, including `0` and `''`. `??` replaces only `null` and `undefined`.

```typescript
const count = 0;

console.log(count || 10);    // 10   (0 is falsy, so the fallback is used: probably a bug)
console.log(count ?? 10);    // 0    (0 is a real value, so it is kept)
```

| Operator | Fallback is used when the left side is... |
|----------|-------------------------------------------|
| `\|\|` | any falsy value: `false`, `0`, `''`, `null`, `undefined`, `NaN` |
| `??` | only `null` or `undefined` |

**Rule:** when you mean "if it is missing, use a default", use `??`. Using `||` can overwrite a legitimate `0`, `false` or empty string. This is a favourite interview question, and it is the "0 is falsy" trap from Lesson 1.4 solved.

## 1.6.16 Combining the shortcuts

```typescript
interface Options {
  retries?: number;
  tags?: string[];
}

function describe(options?: Options): string {
  const retries = options?.retries ?? 0;
  const firstTag = options?.tags?.[0] ?? 'none';
  return `retries=${retries}, firstTag=${firstTag}`;
}

describe();                                  // 'retries=0, firstTag=none'
describe({ retries: 2, tags: ['@smoke'] });  // 'retries=2, firstTag=@smoke'
```

Each `?.` guards a step that might be missing, and each `??` supplies a default. This pattern is very common in test helpers and configuration code.

## 1.6.17 The non-null assertion `!` (a warning)

TypeScript has a way to tell it "I promise this is not missing":

```typescript
const city = user.address!.city;
```

The `!` switches off TypeScript's check. If you are wrong, the program crashes. Prefer `?.` and `??`, or an explicit check. You will see `!` in test code sometimes, and reviewers often flag it. Know what it does and why it is risky.

## Lesson 1.6 — Q&A with answers

**1. What does this line do? `const { email, password } = user;`**
It creates two variables, `email` and `password`, taking the matching properties from `user`. It is the same as `const email = user.email; const password = user.password;`.

**2. In `const { email: userEmail } = user;`, what does the colon mean?**
It means **rename**: take the property `email` and store it in a variable called `userEmail`. It is not a type annotation.

**3. What does `const { title = 'Untitled' } = obj;` do when `obj` has no `title`?**
It gives `title` the default value `'Untitled'`. A default applies only when the property is `undefined`.

**4. What does `const [first, second] = pages;` do?**
It takes the first two items of the array `pages` and stores them in `first` and `second`. For arrays, position matters, not names.

**5. Explain `async ({ page }) => { ... }` in terms of destructuring.**
The function takes **one object** as its parameter. `{ page }` pulls the `page` property out of that object as a variable. It means the same as `async (fixtures) => { const page = fixtures.page; ... }`.

**6. What is the difference between spread and rest?**
Spread **expands** items into a new array or object (`[...a, 'x']`, `{ ...defaults }`). Rest **collects** the remaining items into one (`const [first, ...others] = list`, `function f(...nums)`). Same `...`, opposite direction.

**7. What does this give, and why does order matter?**
```typescript
const a = { ...defaults, retries: 2 };
const b = { retries: 2, ...defaults };
```
For `defaults = { timeout: 15000, retries: 0 }`: `a.retries` is `2` and `b.retries` is `0`. Later properties win, so in `b` the spread of `defaults` overrides the earlier `retries: 2`.

**8. Does spread make a deep copy? What can go wrong?**
No, it makes a **shallow** copy. Nested objects are still shared, so changing a nested value in the copy also changes the original.

**9. What does `...devices['Desktop Chrome']` mean in the config?**
It takes the object of ready-made Desktop Chrome settings from `devices` and spreads its properties into the surrounding object, so the project uses those settings.

**10. What does `user.address?.city` do if `address` is missing?**
It gives `undefined` instead of crashing. `?.` means "only continue if what is on the left exists".

**11. What does `??` do? How is it different from `||`?**
`??` uses the right-hand value only when the left side is `null` or `undefined`. `||` uses it for **any** falsy value, including `0`, `''` and `false`, which can overwrite legitimate values.

**12. What does this print, and why?**
```typescript
const count = 0;
console.log(count || 10);
console.log(count ?? 10);
```
`10` and then `0`. `0` is falsy, so `||` replaces it. `??` keeps it because `0` is not `null` or `undefined`.

**13. What does the `!` in `user.address!.city` do, and why is it risky?**
It tells TypeScript "this is definitely not missing" and switches off the check. If it is missing, the program crashes at run time. Prefer `?.`, `??` or an explicit check.

## Lesson 1.6 — Practice

1. Given `const user = { name: 'Alice', email: 'a@b.com', age: 30 }`, destructure `name` and `email`, and rename `age` to `years`.
2. Write `const greet = ({ name, title = 'Dr' }: { name: string; title?: string }): string => ...` that returns `"Dr Alice"`.
3. Given `const base = { timeout: 15000, retries: 0, headless: true }`, create `custom` by spreading `base` and overriding `retries` to `2`. Print it. Then swap the order and see what changes.
4. Create `const all = [...smoke, ...regression]` from two arrays.
5. Write `function sum(...numbers: number[]): number` and call it with 1, 2, 3.
6. Make a nested object with an optional `address`. Read `user.address?.city` when it is missing, then when it is present.
7. Show with `count = 0` that `count || 10` and `count ?? 10` give different results.
8. Write `function label(options?: { name?: string }): string` that returns the name, or `'anonymous'` when `options` or `name` is missing, using `?.` and `??`.
9. Explain in your own words what `async ({ page, context }) => { ... }` receives and what it takes out.

**Suggested answers**

1. `const { name, email, age: years } = user;`
2. 
```typescript
const greet = ({ name, title = 'Dr' }: { name: string; title?: string }): string => `${title} ${name}`;
greet({ name: 'Alice' });   // 'Dr Alice'
```
3. `{ ...base, retries: 2 }` gives retries 2. `{ retries: 2, ...base }` gives retries 0, because `base` is spread last.
4. `const all = [...smoke, ...regression];`
5. 
```typescript
function sum(...numbers: number[]): number {
  let total = 0;
  for (const n of numbers) total += n;
  return total;
}
sum(1, 2, 3);   // 6
```
6. Missing: `undefined`. Present: the city string.
7. `0 || 10` is `10`. `0 ?? 10` is `0`.
8. `const label = (options?: { name?: string }): string => options?.name ?? 'anonymous';`
9. It receives **one object** and takes out its `page` and `context` properties as two variables.

**What you can now read:**

| Piece | What it means |
|-------|---------------|
| `{ ...devices['Desktop Chrome'] }` (config) | Spread the standard Desktop Chrome settings into this object |
| `async ({ page }) => ...` (tests) | An arrow function whose one parameter is an object, with `page` pulled out of it |
| `forbidOnly: !!process.env.CI` (config) | `!!` turns any value into a real true/false |
| `retries: process.env.CI ? 2 : 0` (config) | Ternary: 2 retries on CI, otherwise 0 |

The `async` and `await` parts are Lesson 1.9.

---

# Stage 1 Part 3 — Mixed review (interview style)

Try answering aloud before reading the answers.

**1. A function parameter can be `string | number`. Why can't you call `toUpperCase()` on it straight away?**
Because it might be a number, and numbers have no `toUpperCase`. You must narrow the type first, for example with `typeof value === 'string'`.

**2. Why is a union of string literals better than plain `string` for something like an environment name?**
It limits the value to the allowed choices, catches typos at compile time, and gives autocomplete.

**3. Why does `let env = 'stage'` fail to be assigned to a variable of type `'local' | 'stage' | 'prod'`, but `const env = 'stage'` works?**
`let` widens the type to `string`, which could be anything. `const` keeps the exact value `'stage'`.

**4. What does `const { page, context } = fixtures;` do?**
Creates two variables, `page` and `context`, from the properties with those names in `fixtures`.

**5. How would you take a config object and change just one setting?**
Spread it and override: `{ ...baseConfig, retries: 2 }`. The later property wins.

**6. When would you use `??` instead of `||`?**
When the value can legitimately be `0`, `false` or an empty string and you only want a default if it is `null` or `undefined`.

**7. What is the risk of `obj!.value`?**
It disables TypeScript's check. If `obj` is actually missing, the program crashes at run time.

**8. Why does spread not fully protect you from changing the original?**
It makes a shallow copy. Nested objects are still shared between the original and the copy.

---

# Glossary

| Word | Meaning |
|------|---------|
| **`as const`** | Keeps exact values and makes them read-only instead of widening them |
| **Coalescing (`??`)** | Uses a fallback only when the left side is `null` or `undefined` |
| **Destructuring** | Pulling properties or items out of an object or array into variables |
| **Discriminant** | A shared property with different literal values that tells union members apart |
| **Discriminated union** | A union of object types distinguished by a discriminant property |
| **Enum** | A named set of fixed values, creating real code at run time |
| **Intersection (`&`)** | A type that must satisfy two types at once |
| **Literal type** | A type allowing exactly one specific value, like `'smoke'` |
| **Narrowing** | Checking a value's type so TypeScript treats it as a more specific type |
| **Non-null assertion (`!`)** | Tells TypeScript a value is not missing, with no safety check |
| **Optional chaining (`?.`)** | Stops and gives `undefined` instead of crashing if something is missing |
| **Pattern** | The left-hand side of a destructuring assignment |
| **Rest (`...`)** | Gathers remaining items into one array or object |
| **Shallow copy** | A copy where nested objects are still shared with the original |
| **Spread (`...`)** | Expands the items of an array or object into a new one |
| **Type alias** | A name for a type, written with `type` |
| **`typeof`** | An operator that checks a value's type at run time |
| **Union type (`\|`)** | A type allowing a value to be one of several types |
| **Widening** | TypeScript replacing an exact value type with a general one, like `'smoke'` to `string` |

---

# Stage 1 topic map (lesson order)

| Lesson | Topic | Status |
|--------|-------|--------|
| 1.1 | Variables, `const`/`let`, basic types, inference | Done (Part 1 PDF) |
| 1.2 | Arrays, objects, interfaces, optional, `readonly` | Done (Part 1 PDF) |
| 1.3 | Functions, arrow functions, callbacks, scope | Done (Part 2 PDF) |
| 1.4 | Decisions and loops | Done (Part 2 PDF) |
| 1.5 | Union types, literal types, `type` aliases, enums vs unions | Done (this PDF) |
| 1.6 | Destructuring, spread, rest, `?.`, `??` | Done (this PDF) |
| 1.7 | `null` and `undefined`, strict mode, narrowing basics | Next |
| 1.8 | **`any` vs `unknown`**, type narrowing in depth, `as` assertions | |
| 1.9 | **Promises, `async`/`await`**, missing `await`, `try`/`catch` | |
| 1.10 | Modules: `import`/`export`, default vs named | |
| 1.11 | Classes: `constructor`, `public`/`private`/`protected`, `readonly` fields | |
| 1.12 | `extends`, `super`, `abstract`, `implements` | |
| 1.13 | Generics (practical) | |
| 1.14 | `interface` vs `type` in depth, utility types | |
| 1.15 | Working with data: JSON, `process.env`, string and array methods in depth | |
| 1.16 | `tsconfig.json`, `@types/node`, linting and formatting awareness | |

---

*End of Stage 1, Part 3. Next: Lesson 1.7 — `null`, `undefined`, strict mode and narrowing.*