# Stage 1, Part 4 — TypeScript from Zero: null and undefined, Strict Mode, `any` vs `unknown`, Narrowing

**Audience:** Someone who knows nothing about TypeScript or Playwright yet.
**Goal:** Handle missing values and unknown data safely, which is the part of TypeScript that separates beginners from experienced engineers.

| Lesson | Topic |
|--------|-------|
| 1.7 | `null`, `undefined`, strict mode, narrowing basics |
| 1.8 | `any` vs `unknown`, narrowing in depth, type guards, `as`, `never` |

Earlier parts: Part 1 (1.1, 1.2), Part 2 (1.3, 1.4), Part 3 (1.5, 1.6). Practise in the [TypeScript Playground](https://www.typescriptlang.org/play). Every lesson ends with **Q&A with answers** and **practice with suggested answers**.

---

# Lesson 1.7 — `null`, `undefined`, strict mode and narrowing

In 1.6 you used `?.` and `??` to handle values that might be "nothing". This lesson explains what that "nothing" is, and the setting that makes TypeScript catch these bugs.

## 1.7.1 Two kinds of "nothing"

| Value | Meaning | Typical source |
|---|---|---|
| `undefined` | "Nothing has been set." | A missing property, a variable never assigned, a function that returns nothing |
| `null` | "Deliberately empty." | Code that says "there is no value here" on purpose |

```typescript
let a: string | undefined;          // declared, never assigned
console.log(a);                     // undefined

let b: string | null = null;        // deliberately empty
```

**Rule of thumb:** `undefined` is "not provided", `null` is "intentionally nothing". Both are falsy, and `??` and `?.` treat them the same way.

```typescript
null == undefined    // true  (loose equality)
null === undefined   // false (strict equality)
```

Always use `===` (Lesson 1.4). The one common exception is `value == null`, a shorthand that checks for both. Many teams ban it, so prefer explicit checks.

## 1.7.2 Where you meet them in Playwright code

- `locator.textContent()` can return `null` if the element has no text.
- `process.env.BASE_URL` is `string | undefined`, because the variable might not be set.
- Getting an attribute such as `href` can return `null` when the attribute doesn't exist.
- Optional properties (`retries?: number`) are `number | undefined`.

## 1.7.3 The famous crash

```typescript
const text: string | null = getText();
console.log(text.toUpperCase());   // crashes if text is null
```

In JavaScript the error is *Cannot read properties of null*. It is probably the most common runtime error in the language.

## 1.7.4 Strict mode: TypeScript's safety switch

TypeScript has a setting called **`strict`** in `tsconfig.json` (studied in Lesson 1.16). It turns on a group of safety checks. The most important is **`strictNullChecks`**.

**With `strictNullChecks` OFF:** `null` and `undefined` are allowed everywhere, silently.

```typescript
let name: string = null;   // allowed, but dangerous
name.toUpperCase();        // crashes at run time
```

**With `strictNullChecks` ON (what you want):** `string` means a real string, never `null` or `undefined`.

```typescript
let name: string = null;            // ERROR
let name2: string | null = null;    // OK: you said it can be null
name2.toUpperCase();                // ERROR: 'name2' is possibly 'null'
```

The compiler forces you to deal with "nothing" before using a value, turning run-time crashes into compile-time errors.

Other checks in `strict` include `noImplicitAny` (Lesson 1.8), `strictFunctionTypes`, `strictPropertyInitialization` and a few more.

**Interview answer:** "I always enable `strict: true`. It makes `null` and `undefined` explicit in types and bans implicit `any`, which catches a whole class of bugs before the tests run."

## 1.7.5 Handling `null` and `undefined` (narrowing)

**1. An `if` check (explicit):**
```typescript
function shout(text: string | null): string {
  if (text === null) {
    return 'nothing';
  }
  return text.toUpperCase();   // text is string here
}
```

**2. Truthiness check (short, but careful):**
```typescript
if (text) {
  text.toUpperCase();   // OK: text is a non-empty string here
}
```
`''` (empty string) is falsy too, so this skips empty strings as well as `null`.

**3. Optional chaining `?.`:**
```typescript
const upper = text?.toUpperCase();   // string | undefined
```

**4. Nullish default `??`:**
```typescript
const safe = text ?? 'default';      // always a string
```

| Situation | Use |
|---|---|
| You want different behaviour when missing | `if (x === null)` or `if (x === undefined)` |
| You just want a fallback value | `??` |
| You want to safely read a property or call a method | `?.` |
| Empty string or `0` should count as "missing" | truthiness (`if (x)`), deliberately |

## 1.7.6 Checking for both at once

```typescript
function show(value: string | null | undefined): string {
  if (value === null || value === undefined) {
    return 'missing';
  }
  return value;   // string here
}
```

## 1.7.7 Narrowing is flow-based

TypeScript follows your code's flow. After a check, it knows more:

```typescript
function f(x: string | undefined) {
  if (x === undefined) {
    return;                // leaves the function early
  }
  console.log(x.length);   // x is string here, because we returned above
}
```

This early-return style is called a **guard clause**. It keeps code flat and readable.

## 1.7.8 Narrowing and callbacks (a common trap)

```typescript
let text: string | null = getText();

if (text !== null) {
  setTimeout(() => {
    console.log(text.toUpperCase());   // may ERROR: text could have changed
  }, 100);
}
```

Inside a callback, TypeScript may lose the narrowing for a variable that could be reassigned. The safe fix is to copy it into a `const`:

```typescript
if (text !== null) {
  const safeText = text;
  setTimeout(() => safeText.toUpperCase(), 100);
}
```

## 1.7.9 Optional properties and parameters

`?` means "may be missing", which is `undefined`:

```typescript
interface Options {
  retries?: number;     // type is number | undefined
}

function run(options: Options) {
  const retries = options.retries ?? 0;
}

function greet(name?: string) {           // name is string | undefined
  console.log(name ?? 'stranger');
}
```

## 1.7.10 `void` vs `undefined`

```typescript
function log(msg: string): void {
  console.log(msg);
}
const result = log('hi');   // result is undefined
```

`void` tells readers "ignore the return value". It is a type for function results only.

## 1.7.11 The non-null assertion `!` revisited

```typescript
const text = await locator.textContent();
text!.trim();            // risky: crashes if null
text?.trim();            // safe: undefined if null
(text ?? '').trim();     // safe: always a string
```

(`await` is explained in Lesson 1.9.) Prefer the safe forms.

## 1.7.12 Common mistakes

| Mistake | Why it's a problem | Fix |
|---|---|---|
| `if (count)` when `0` is valid | `0` is falsy | `if (count !== undefined)` |
| `value \|\| 'default'` when `''` or `0` is valid | Overwrites real values | `value ?? 'default'` |
| `x!` everywhere to silence errors | Brings crashes back | Check, `?.` or `??` |
| `strict: false` to "make errors go away" | Hides real bugs | Fix the code; keep strict on |
| Comparing with `==` | Type coercion surprises | Use `===` |

## Lesson 1.7 — Q&A with answers

**1. What is the difference between `null` and `undefined`?**
`undefined` means a value was never provided or set. `null` means "deliberately empty". Both are falsy and both are "nothing", but they are different values (`null === undefined` is `false`).

**2. What is `strictNullChecks`, and why turn it on?**
A setting (part of `strict`) that stops `null` and `undefined` being silently allowed in every type. With it on, `string` means a real string, and you must write `string | null` when nothing is possible. The compiler then forces you to handle the "nothing" case, so crashes become compile errors.

**3. Why is this an error under strict mode?**
```typescript
const t: string | null = getText();
t.toUpperCase();
```
`t` might be `null`, and `null` has no `toUpperCase`. Narrow first (an `if`), or use `?.` or `??`.

**4. Name four ways to handle a possibly-missing value.**
An explicit `if` check, a truthiness check, optional chaining `?.`, and nullish coalescing `??`.

**5. Why can `if (value)` be a bug when checking for missing values?**
It treats `0`, `''` and `false` as missing too, because they're falsy. If those are valid values, check explicitly or use `??`.

**6. What is a guard clause?**
An early `return` (or `throw`) when a value is missing, so the rest of the function can safely assume it exists. TypeScript narrows the type for the rest of the function.

**7. What type does `retries?: number` really have?**
`number | undefined`.

**8. `process.env.BASE_URL` has what type? How do you use it safely?**
`string | undefined`. Use a fallback: `process.env.BASE_URL ?? 'http://localhost:3000'`.

**9. Why is `text!.trim()` risky?**
`!` switches off TypeScript's check. If `text` is `null`, it crashes at run time. Prefer `text?.trim()` or `(text ?? '').trim()`.

**10. What is the difference between `void` and `undefined`?**
`undefined` is an actual value. `void` is a return type meaning "the caller shouldn't use the result". A function without a `return` has type `void` and gives back `undefined`.

**11. What does `strict: true` include?**
A group of checks: `strictNullChecks`, `noImplicitAny`, `strictFunctionTypes`, `strictPropertyInitialization` and others. Keep it on for a new project.

**12. Why use `===` and not `==`?**
`==` converts types before comparing, giving surprising results (like `0 == ''` being `true`). `===` compares without conversion.

## Lesson 1.7 — Practice

1. Write `function describe(value: string | null | undefined): string` that returns `'missing'` for `null` or `undefined`, otherwise the value in uppercase.
2. Rewrite it using `??` and `?.` in one line.
3. Write `function firstChar(text?: string): string` using a guard clause that returns `''` when `text` is missing.
4. With `const count: number | undefined = 0`, show that `count || 5` and `count ?? 5` give different results.
5. Write `const base = process.env.BASE_URL ?? 'http://localhost:3000'`. What is its type, and why?
6. Explain in your own words why `strict: true` is worth keeping on.

**Suggested answers**

1.
```typescript
function describe(value: string | null | undefined): string {
  if (value === null || value === undefined) return 'missing';
  return value.toUpperCase();
}
```
2. `const describe = (v: string | null | undefined): string => v?.toUpperCase() ?? 'missing';`
3.
```typescript
function firstChar(text?: string): string {
  if (text === undefined) return '';
  return text[0] ?? '';
}
```
4. `0 || 5` gives `5`. `0 ?? 5` gives `0`.
5. `string`, because `??` removes the `undefined` option by supplying a string fallback.
6. It makes "possibly missing" part of the type, so TypeScript warns about crashes before you run anything.

---

# Lesson 1.8 — `any`, `unknown`, narrowing in depth and `as`

Lesson 1.7 covered a value that might be missing. This lesson covers a value whose type you don't know at all. That happens with JSON, API responses, `catch` errors and data from files.

## 1.8.1 `any`: switching TypeScript off

```typescript
let x: any = 5;
x = 'hello';          // fine
x.foo.bar.baz();      // fine for the compiler, crashes at run time
x.toUpperCase();      // fine for the compiler, crashes if x is a number
```

TypeScript performs no checks on an `any` value. Every mistake shows up at run time.

**`any` spreads.** A value derived from an `any` is also `any`:

```typescript
const data: any = JSON.parse(text);
const name = data.user.name;       // name is any too
const upper = name.toUpperCase();  // upper is any too
```

**Where `any` sneaks in:** `JSON.parse(...)` returns `any`; parameters with no type when `noImplicitAny` is off; old libraries with no type information; someone quickly "fixing" an error with `: any`.

**Interview answer:** "`any` opts out of type checking and spreads through the code, so I avoid it. When I don't know a type, I use `unknown` and narrow it."

## 1.8.2 `noImplicitAny`

```typescript
function double(x) {          // ERROR: Parameter 'x' implicitly has an 'any' type
  return x * 2;
}

function double(x: number) {  // fine
  return x * 2;
}
```

Writing `: any` yourself is still allowed, but it is now a visible, deliberate choice.

## 1.8.3 `unknown`: the safe version of "I don't know"

`unknown` also means "could be anything", but **you can't use the value until you check what it is.**

```typescript
let x: unknown = 5;
x = 'hello';             // fine: anything can be assigned to unknown

x.toUpperCase();         // ERROR: 'x' is of type 'unknown'
x + 1;                   // ERROR

if (typeof x === 'string') {
  x.toUpperCase();       // fine: x is string here
}
```

| | `any` | `unknown` |
|---|---|---|
| Can hold any value | Yes | Yes |
| Can you use it without checking? | **Yes** (unsafe) | **No** (compiler forces a check) |
| Spreads to other values | Yes | No |
| Safe to use | No | Yes |

**Mental model:** `any` is "trust me, I know what it is". `unknown` is "I don't know, so make me prove it."

## 1.8.4 Narrowing tools in depth

**1. `typeof`: for primitives.**
```typescript
typeof x === 'string'
typeof x === 'number'
typeof x === 'boolean'
typeof x === 'undefined'
typeof x === 'object'     // careful: also true for null and arrays
typeof x === 'function'
```
`typeof null` is `'object'`, an old JavaScript quirk. Check `x !== null` as well.

**2. Equality `===`:**
```typescript
if (status === 'ok') { ... }       // narrows a literal union
```

**3. `in`: does this property exist?**
```typescript
type Cat = { meow: () => void };
type Dog = { bark: () => void };

function speak(pet: Cat | Dog) {
  if ('meow' in pet) {
    pet.meow();      // pet is Cat here
  } else {
    pet.bark();      // pet is Dog here
  }
}
```

**4. `instanceof`: was it made from this class?**
```typescript
function describe(err: unknown): string {
  if (err instanceof Error) {
    return err.message;     // err is Error here
  }
  return String(err);
}
```
This is the standard way to handle errors in `catch` blocks.

**5. `Array.isArray`:**
```typescript
if (Array.isArray(x)) {
  x.length;      // x is an array here
}
```

**6. Discriminant property (1.5.9):** `if (result.status === 'ok') { result.data; }`

**7. Truthiness and null checks (1.7).**

## 1.8.5 Custom type guards: `x is T`

When built-in checks aren't enough, write a function with a **type predicate** return type:

```typescript
interface User {
  name: string;
  age: number;
}

function isUser(value: unknown): value is User {
  return (
    typeof value === 'object' &&
    value !== null &&
    typeof (value as Record<string, unknown>).name === 'string' &&
    typeof (value as Record<string, unknown>).age === 'number'
  );
}

const data: unknown = JSON.parse('{"name":"Alice","age":30}');

if (isUser(data)) {
  console.log(data.name.toUpperCase());   // data is User here
}
```

`value is User` tells TypeScript: "if this function returns `true`, treat the argument as `User`". It is a promise you must keep: if your checks are wrong, TypeScript trusts you anyway.

Don't memorise the body. Remember the **idea**: for data from outside your program, check its shape at run time, and a type guard teaches the compiler about the result. (`Record<string, unknown>` is a utility type from Lesson 1.14: "an object with string keys and unknown values".)

## 1.8.6 Type assertions with `as`

An **assertion** tells TypeScript: "I know better than you what this type is."

```typescript
const data = JSON.parse(text) as User;
```

**An assertion does not check or convert anything at run time.** It only changes what the compiler believes.

```typescript
const data = JSON.parse('{"name": 5}') as User;
data.name.toUpperCase();    // compiler is happy, run time crashes: name is a number
```

| | Narrowing (`typeof`, `in`, guards) | Assertion (`as`) |
|---|---|---|
| Checks at run time? | Yes | **No** |
| Safe if data is wrong? | Yes, takes the other branch | No, crashes later |
| Use for | Unknown or union values | When you really know more than the compiler |

TypeScript blocks impossible assertions such as `5 as string`. The **double assertion `as unknown as T`** forces any assertion through. It is a red flag in code review, and a last resort (for example, building fake objects in tests).

## 1.8.7 `as const` vs `as Type`

- `as const` (1.5.12) keeps exact, read-only values. It is safe.
- `as Type` overrides the compiler's belief. It is unchecked.

## 1.8.8 `unknown` in `catch`

With strict mode, the variable in a `catch` block is `unknown`, because anything can be thrown in JavaScript, not only `Error` objects.

```typescript
try {
  riskyThing();
} catch (err) {            // err is unknown
  if (err instanceof Error) {
    console.log(err.message);
  } else {
    console.log('Unknown error', err);
  }
}
```

Lesson 1.9 builds on this.

## 1.8.9 `never` (a brief look)

`never` is the type for something that **can never happen**. A function that always throws returns `never`:

```typescript
function fail(message: string): never {
  throw new Error(message);
}
```

It is also used for **exhaustive checks** on unions:

```typescript
type Env = 'local' | 'stage' | 'prod';

function url(env: Env): string {
  switch (env) {
    case 'local': return 'http://localhost';
    case 'stage': return 'https://stage.example.com';
    case 'prod': return 'https://example.com';
    default: {
      const _check: never = env;   // ERROR if a new Env is added and not handled
      return _check;
    }
  }
}
```

If someone adds `'dev'` to `Env` and forgets the `switch`, TypeScript flags the mistake. Know that `never` exists and what it means.

## 1.8.10 Putting it together: safe handling of external data

```typescript
interface Credentials {
  email: string;
  password: string;
}

function isCredentials(value: unknown): value is Credentials {
  return (
    typeof value === 'object' &&
    value !== null &&
    typeof (value as Record<string, unknown>).email === 'string' &&
    typeof (value as Record<string, unknown>).password === 'string'
  );
}

function parseCredentials(text: string): Credentials {
  const raw: unknown = JSON.parse(text);   // annotate as unknown, not any
  if (!isCredentials(raw)) {
    throw new Error('Invalid credentials file');
  }
  return raw;                              // safe: Credentials
}
```

Three steps: **receive as `unknown`**, **check the shape** with a guard, and **fail loudly and early** if the data is wrong. You'll apply this to JSON and CSV in Lesson 1.15.

## 1.8.11 Rules of thumb

| Situation | Use |
|---|---|
| You know the type | Write it |
| You don't know the type (JSON, API, `catch`) | `unknown`, then narrow |
| A real shape check needs reusing | A type guard (`x is T`) |
| You are sure, and a check is impossible | `as Type`, sparingly, with a comment |
| You're tempted to write `any` | Try `unknown`, a union or a generic (1.13) first |
| You must use `any` (legacy library) | Keep it contained and add a comment |

## Lesson 1.8 — Q&A with answers

**1. What does `any` do, and why is it dangerous?**
It turns off type checking for that value. Anything is allowed, so mistakes appear at run time. It also spreads: anything derived from an `any` value is `any` too.

**2. What is `unknown`, and how is it different from `any`?**
Both can hold any value. With `unknown`, TypeScript won't let you use the value until you narrow it. With `any`, you can use it freely and unsafely.

**3. What does `noImplicitAny` do?**
It makes TypeScript error when it would silently fall back to `any`, such as an untyped function parameter.

**4. Why does `JSON.parse` need care?**
It returns `any`, so nothing checks the data's shape. Store the result as `unknown` and validate it before use.

**5. Name five ways to narrow a type.**
`typeof`, `===` equality, `in`, `instanceof`, `Array.isArray`, a discriminant property, truthiness and null checks, and custom type guards.

**6. Why is `typeof x === 'object'` not enough to confirm a real object?**
`typeof null` is also `'object'`, and arrays are objects too. Also check `x !== null`, and `Array.isArray` if arrays matter.

**7. What does `value is User` in a return type mean?**
A **type predicate**. If the function returns `true`, TypeScript treats the argument as `User` afterwards. It trusts you to have written the checks correctly.

**8. Does `as` check or convert the value at run time?**
No. It only changes what the compiler believes. If the real data doesn't match, you get crashes later.

**9. When is `as` acceptable?**
When you know something the compiler can't, and a real check isn't possible. Use it sparingly, ideally with a comment.

**10. What is the difference between `as const` and `as Type`?**
`as const` keeps exact read-only values and is safe. `as Type` overrides the compiler's belief without checking.

**11. What type is the variable in `catch (err)` under strict mode, and how do you use it?**
`unknown`. Narrow it first, usually with `err instanceof Error`, before reading `err.message`.

**12. What is `never`?**
The type of something that can't happen: a function that always throws, or the leftover case after every union member has been handled. It's used for exhaustive checks.

**13. How would you read a JSON file safely in TypeScript?**
Parse it into `unknown`, validate its shape with a type guard (or a schema library), and throw a clear error if invalid. Only then use it as your interface type.

**14. What does the `in` operator narrow?**
It checks whether a property exists on an object, narrowing a union of object types to the one that has that property.

## Lesson 1.8 — Practice

1. Write `function lengthOf(x: unknown): number` that returns the string's length for a string, the array's length for an array, and `0` otherwise.
2. Write `function message(err: unknown): string` that returns `err.message` for an `Error`, and `String(err)` otherwise.
3. Given `type Cat = { meow(): void }; type Dog = { bark(): void };`, write `speak(pet: Cat | Dog)` using `in`.
4. Write `isStringArray(value: unknown): value is string[]`.
5. Explain why `JSON.parse(text) as User` is risky, and how you'd make it safe.
6. What is wrong with `function f(x) { return x; }` under `strict`? Fix it.
7. Explain in two sentences when you'd choose `unknown` over `any`.

**Suggested answers**

1.
```typescript
function lengthOf(x: unknown): number {
  if (typeof x === 'string') return x.length;
  if (Array.isArray(x)) return x.length;
  return 0;
}
```
2.
```typescript
function message(err: unknown): string {
  return err instanceof Error ? err.message : String(err);
}
```
3.
```typescript
function speak(pet: Cat | Dog): void {
  if ('meow' in pet) pet.meow();
  else pet.bark();
}
```
4.
```typescript
function isStringArray(value: unknown): value is string[] {
  return Array.isArray(value) && value.every((item) => typeof item === 'string');
}
```
5. `as User` is only a claim. If the JSON is wrong, you crash later. Parse to `unknown`, check with a type guard, and throw if invalid.
6. `x` is implicitly `any`. Fix: `function f(x: string) { return x; }`.
7. Use `unknown` whenever you don't know a value's type, because it forces a check before use. `any` would silently hide mistakes.

---

# Stage 1 Part 4 — Mixed review (interview style)

**1. Your test reads `process.env.USER_EMAIL`. What is its type and how do you use it safely?**
`string | undefined`. Provide a fallback with `??`, or check it and throw a clear error if it is required.

**2. `await locator.textContent()` returns `string | null`. How do you get a trimmed value safely?**
`(text ?? '').trim()` or `text?.trim() ?? ''`.

**3. Why prefer `unknown` over `any` for a parsed JSON file?**
`unknown` forces you to validate before use; `any` silently disables checking and spreads.

**4. A teammate wrote `const user = JSON.parse(text) as User`. What do you say in review?**
`as` doesn't validate anything. Parse to `unknown`, validate with a type guard or schema, and fail early on bad data.

**5. What happens to `value || 'default'` when `value` is `0`?**
It returns `'default'`, because `0` is falsy. Use `??` if `0` is valid.

**6. What does `catch (err)` give you under strict mode, and what must you do?**
`err` is `unknown`. Narrow with `instanceof Error` before using `err.message`.

**7. How does a type guard differ from an `as` assertion?**
A guard runs a real check at run time and narrows only if it passes. An assertion performs no check.

**8. What does `strict: true` buy you in one sentence?**
It makes missing values and unknown types explicit, so TypeScript catches those bugs before the tests run.

---

# Glossary

| Word | Meaning |
|------|---------|
| **`any`** | A type that disables all checking for a value; spreads to values derived from it |
| **Assertion (`as`)** | Telling the compiler a value's type, with no run-time check |
| **Guard clause** | An early `return` or `throw` for the unwanted case |
| **`in` operator** | Checks whether a property exists on an object; narrows unions |
| **`instanceof`** | Checks whether a value was created from a given class |
| **`never`** | The type of something that can't happen |
| **`noImplicitAny`** | Strict check that errors when TypeScript would silently use `any` |
| **`null`** | A deliberately empty value |
| **Non-null assertion (`!`)** | Tells TypeScript a value isn't missing, with no check |
| **Narrowing** | Using a check so TypeScript treats a value as a more specific type |
| **`strict`** | A `tsconfig` setting that turns on a group of safety checks |
| **`strictNullChecks`** | Makes `null` and `undefined` separate types that must be handled |
| **Type guard** | A function with return type `x is T` that narrows a value |
| **Type predicate** | The `x is T` part of a type guard's return type |
| **`undefined`** | A value that was never set or provided |
| **`unknown`** | A type for any value that must be checked before use |
| **`void`** | A return type meaning "ignore the result" |

---

# Stage 1 topic map (lesson order)

| Lesson | Topic | Status |
|--------|-------|--------|
| 1.1 | Variables, `const`/`let`, basic types, inference | Done (Part 1) |
| 1.2 | Arrays, objects, interfaces, optional, `readonly` | Done (Part 1) |
| 1.3 | Functions, arrow functions, callbacks, scope | Done (Part 2) |
| 1.4 | Decisions and loops | Done (Part 2) |
| 1.5 | Union types, literal types, `type` aliases, enums vs unions | Done (Part 3) |
| 1.6 | Destructuring, spread, rest, `?.`, `??` | Done (Part 3) |
| 1.7 | `null`, `undefined`, strict mode, narrowing basics | Done (this PDF) |
| 1.8 | `any` vs `unknown`, narrowing, type guards, `as`, `never` | Done (this PDF) |
| 1.9 | **Promises, `async`/`await`**, missing `await`, `try`/`catch` | Next |
| 1.10 | Modules: `import`/`export`, default vs named | |
| 1.11 | Classes: `constructor`, `public`/`private`/`protected`, `readonly` fields | |
| 1.12 | `extends`, `super`, `abstract`, `implements` | |
| 1.13 | Generics (practical) | |
| 1.14 | `interface` vs `type` in depth, utility types | |
| 1.15 | Data: JSON, `process.env`, string and array methods | |
| 1.16 | `tsconfig.json`, `@types/node`, linting awareness | |

---

*End of Stage 1, Part 4. Next: Lesson 1.9 — Promises and `async`/`await`.*
