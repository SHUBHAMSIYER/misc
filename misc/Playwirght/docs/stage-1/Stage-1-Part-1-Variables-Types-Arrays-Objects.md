# Stage 1, Part 1 — TypeScript from Zero: Variables, Types, Arrays, Objects and Interfaces

**Audience:** Someone who knows nothing about TypeScript or Playwright yet.
**Goal:** Be able to read and write the basic building blocks of test code, and explain them in an interview.

**Lessons in this document**

| Lesson | Topic |
|--------|-------|
| 1.1 | Variables, `const` and `let`, the basic types, inference, strings, numbers, booleans |
| 1.2 | Arrays, objects, interfaces, optional properties, `readonly`, tuples |

**How to practise:** open the [TypeScript Playground](https://www.typescriptlang.org/play) in your browser, paste code on the left, and read the output and any errors on the right. No setup needed.

Every lesson ends with **Q&A with answers** and **practice exercises**. A **glossary** is at the end.

---

# Lesson 1.1 — Variables and your first types

## 1.1.1 What is a variable?

A **variable** is a named box that holds a value, so you can use the value later by its name.

```typescript
const siteName = 'Playground';
```

Reading this left to right:

| Part | Meaning |
|------|---------|
| `const` | "Create a variable that cannot be re-pointed to another value" |
| `siteName` | The name you chose for the box |
| `=` | "Put the value on the right into the box" (this is **assignment**, not a maths "equals") |
| `'Playground'` | The value, which is a piece of text |
| `;` | Ends the statement, like a full stop |

Later, `siteName` anywhere in your code means `'Playground'`.

## 1.1.2 `const` and `let`

There are two ways to create a variable that you will use constantly.

```typescript
const baseUrl = 'https://playground.qatools.dev';
let attempts = 0;

attempts = 1;   // allowed, because it was created with let
baseUrl = 'x';  // ERROR, because it was created with const
```

| Keyword | Can you give it a new value later? | Use when |
|---------|-----------------------------------|----------|
| `const` | No | The value will not change. **This is your default.** |
| `let` | Yes | The value needs to change, like a counter |

You may also see `var` in old code. It is an older version of `let` with confusing rules. **Do not use it.** Interviewers sometimes ask about it, so know that it exists and why it is avoided.

**Rule of thumb:** start with `const`, and switch to `let` only when the code truly needs to reassign.

## 1.1.3 What is a type?

A **type** says what kind of value something is. TypeScript's three most basic types:

| Type | What it holds | Examples |
|------|---------------|----------|
| `string` | Text | `'hello'`, `"hello"`, `` `hello` `` |
| `number` | Any number, whole or decimal | `42`, `3.14`, `-7`, `15_000` |
| `boolean` | Only true or false | `true`, `false` |

(`15_000` is just `15000`. The underscore is only there to make big numbers readable. You will see it in the Playwright config file as a timeout.)

## 1.1.4 Writing the type: type annotation

You can state the type yourself after the name, with a colon:

```typescript
const siteName: string = 'Playground';
let attempts: number = 0;
const isHeadless: boolean = true;
```

The `: string` part is called a **type annotation**. It tells TypeScript, and every person reading the code, what kind of value the variable must always hold.

## 1.1.5 Why bother? TypeScript catches mistakes

```typescript
let attempts: number = 0;
attempts = 'three';   // ERROR
```

TypeScript reports something like: *Type 'string' is not assignable to type 'number'.*

This error appears **in your editor, before you run anything**. In plain JavaScript, that mistake would only show up later, sometimes in the middle of a test run. That is the main reason teams use TypeScript.

## 1.1.6 Type inference: TypeScript can work it out

You do not always need to write the type. When you give the value immediately, TypeScript **infers** (works out) the type:

```typescript
const siteName = 'Playground';   // TypeScript knows this is a string
let attempts = 0;                // TypeScript knows this is a number
```

Both lines are just as safe as the annotated versions.

When should you write the type explicitly?

- When there is **no value yet** at creation time.
- When it helps the reader, especially on **function inputs and outputs** (Lesson 1.7).
- When you want to be strict about the allowed type.

Otherwise, let inference do the work. Over-annotating everything is considered noisy.

## 1.1.7 A detail that surprises beginners: `const` narrows the type

```typescript
const mode = 'smoke';   // TypeScript treats the type as exactly 'smoke'
let mode2 = 'smoke';    // TypeScript treats the type as string (any text)
```

With `const`, the value can never change, so TypeScript remembers the exact value. This idea becomes important in Lesson 1.4 (union types). Just notice it for now.

## 1.1.8 Strings in detail

Three ways to write text:

```typescript
const a = 'single quotes';
const b = "double quotes";
const c = `backticks`;
```

Single and double quotes behave the same. Teams pick one style.

**Backticks** are special. They allow values inside the text, called a **template string**:

```typescript
const name = 'Shop';
const title = `Open the ${name} page`;
// title is: Open the Shop page
```

Anything inside `${ ... }` is calculated and inserted. You will use this constantly for test names, URLs and messages.

Useful string extras:

```typescript
const email = 'User@Example.com';
email.toLowerCase();   // 'user@example.com'
email.length;          // 16 (number of characters)
email.includes('@');   // true
```

Here `.toLowerCase()` is a **method**: a built-in action attached to the value. You write the value, a dot, then the action name.

## 1.1.9 Numbers in detail

```typescript
const timeout = 15000;
const total = 2 + 3;      // 5
const half = 10 / 4;      // 2.5
const rest = 10 % 3;      // 1  (% gives the remainder)
```

Common operators: `+` add, `-` subtract, `*` multiply, `/` divide, `%` remainder.

## 1.1.10 Booleans and comparing values

A boolean is the result of a question:

```typescript
const age = 20;
age > 18;       // true
age === 20;     // true   (three equals signs compare two values)
age !== 20;     // false  (not equal)
```

**Important:** use `===` (three equals) to compare. A single `=` assigns. A double `==` exists but behaves in surprising ways, so teams avoid it.

Combine questions with:

| Operator | Meaning |
|----------|---------|
| `&&` | AND: both must be true |
| `\|\|` | OR: at least one must be true |
| `!` | NOT: flips true and false |

```typescript
const isCi = true;
const isSmoke = false;
isCi && isSmoke;   // false
isCi || isSmoke;   // true
!isCi;             // false
```

## 1.1.11 Comments

Text the computer ignores, for humans:

```typescript
// This is a one-line comment

/* This one
   spans several lines */
```

Good comments explain **why**, not what. A comment saying "adds 1" next to `x = x + 1` is useless.

## 1.1.12 Printing to see a value

```typescript
console.log('Timeout is', 15000);
```

`console.log(...)` prints to the terminal. It is the simplest way to look at a value while learning or debugging. In the TypeScript Playground, use the **Run** button and the output shows in the panel.

## 1.1.13 Naming rules and conventions

- Names can contain letters, digits, `_` and `$`, but cannot start with a digit.
- They are **case sensitive**: `siteName` and `sitename` are different.
- The standard style is **camelCase**: first word lowercase, later words start with a capital. For example `baseUrl`, `loginButton`, `isHeadless`.
- Choose names that say what the value is: `timeoutMs` is better than `t`.

## 1.1.14 Where you will see this in tests

You have not met Playwright yet, but these lines will look familiar later:

```typescript
const baseUrl = 'https://playground.qatools.dev';
const timeoutMs = 15_000;
const isCi = true;
const title = `Heading on ${baseUrl}`;
```

Same ideas, nothing new.

## Lesson 1.1 — Q&A with answers

**1. What is a variable?**
A named box that holds a value, so you can refer to the value by name later.

**2. What is the difference between `const` and `let`? Which is your default?**
`const` cannot be given a new value after creation; `let` can. `const` is the default. Switch to `let` only when the code must reassign.

**3. Why do teams avoid `var`?**
It is an older keyword with confusing scoping rules that cause bugs. `const` and `let` replaced it.

**4. Name the three basic types and give one example value of each.**
`string`: `'hello'`. `number`: `42`. `boolean`: `true`.

**5. What error will this produce, and why does it matter?**
```typescript
let attempts: number = 0;
attempts = 'three';
```
TypeScript says a `string` is not assignable to a `number`. It matters because the mistake is caught **in the editor before running**, not in the middle of a test run.

**6. What is type inference? Is `const x = 5;` less safe than `const x: number = 5;`?**
Inference is TypeScript working out the type from the value you gave. Both are equally safe. The first just does not repeat what is already obvious.

**7. What is wrong with this line, and how do you fix it?**
```typescript
const pageTitle = 'Open the ${name} page';
```
Regular quotes do not insert values, so you would get the literal text `${name}`. Use **backticks**: `` `Open the ${name} page` ``.

**8. What does `age === 20` do, and how is it different from `age = 20`?**
`===` **compares** and gives `true` or `false`. A single `=` **assigns** a value. Mixing them up is a classic mistake.

**9. What do these give: `true && false`, `true || false`, `!true`?**
`false`, `true`, `false`.

**10. What is camelCase? Give an example for a variable holding a login button's text.**
First word lowercase, each following word capitalized, no spaces. For example `loginButtonText`.

## Lesson 1.1 — Practice

1. Create `const siteName` with the text `Playground` and `let visits` with the number `0`. Change `visits` to `1`. Now try to change `siteName`. What error do you see?
2. Create a `const` called `baseUrl` and use a template string to build `Opening https://playground.qatools.dev` from it.
3. Write a boolean expression that is true only when `visits` is greater than 0 **and** `siteName` equals `'Playground'`.
4. Try `let count: number = 'five';` and read the error message out loud, in your own words.

**Suggested answers**

1. `siteName = 'x'` gives an error about assigning to a constant variable.
2. ``const message = `Opening ${baseUrl}`;``
3. `visits > 0 && siteName === 'Playground'`
4. The error says a `string` cannot be assigned to type `number`.

---

# Lesson 1.2 — Arrays, objects and interfaces

Lesson 1.1 covered single values (text, numbers, true/false). Real tests deal with **many values** and **groups of related values**, such as a list of tags or a test user with an email and a password. That is what arrays and objects are for.

## 1.2.1 What is an array?

An **array** is an ordered list of values, written inside square brackets and separated by commas.

```typescript
const tags = ['@smoke', '@regression', '@login'];
const timeouts = [5000, 15000, 30000];
```

TypeScript infers the type of `tags` as "a list of strings". You can also write it yourself:

```typescript
const tags: string[] = ['@smoke', '@regression'];
const timeouts: number[] = [5000, 15000];
```

`string[]` reads as "an array of strings". There is an equivalent spelling, `Array<string>`, which you will meet again with generics. Both mean the same thing.

An array can be empty:

```typescript
const results: string[] = [];
```

Here you **must** write the type. With no values, TypeScript cannot work out what the list will hold.

## 1.2.2 Reading items: the index

Each item has a position number called an **index**, and counting **starts at 0**, not 1.

```typescript
const tags = ['@smoke', '@regression', '@login'];

tags[0];       // '@smoke'
tags[1];       // '@regression'
tags[2];       // '@login'
tags.length;   // 3  (how many items)
```

The last item is at index `length - 1`. Asking for an index that does not exist (`tags[10]`) gives `undefined` at run time, which means "nothing there". We cover `undefined` properly in Lesson 1.16.

## 1.2.3 Common array actions

These are **methods** (actions attached to the value), used with a dot:

```typescript
const tags = ['@smoke', '@login'];

tags.push('@regression');      // adds to the end -> ['@smoke', '@login', '@regression']
tags.includes('@smoke');       // true / false: is it in the list?
tags.indexOf('@login');        // 1 (position), or -1 if not found
tags.join(', ');               // '@smoke, @login, @regression' (one text)
```

Notice that `tags.push(...)` works even though `tags` is a `const`. `const` stops you from **replacing the whole array** (`tags = []` is an error). It does not stop you from changing what is inside. This comes up in interviews.

## 1.2.4 Looping over an array

To do something for each item, use `for...of`:

```typescript
const pages = ['/', '/shop', '/clinic'];

for (const path of pages) {
  console.log('Visiting', path);
}
```

Read it as: "for each `path` in `pages`, run the block between the curly braces". The `const` here is fine because each pass creates a fresh `path`.

You will use exactly this pattern later to generate one test per row of data.

## 1.2.5 Three array methods you will see all the time

These take a small function. Functions are taught in Lesson 1.7, so treat this as a preview and do not worry if the arrow `=>` looks odd.

```typescript
const prices = [10, 25, 40];

prices.map(p => p * 2);          // [20, 50, 80]   - transform every item
prices.filter(p => p > 20);      // [25, 40]       - keep items that pass a test
prices.find(p => p > 20);        // 25             - first item that passes, or undefined
```

`p => p * 2` means "given `p`, give back `p * 2`". Come back to this after Lesson 1.7.

## 1.2.6 Tuples (a light mention)

A **tuple** is an array with a fixed length where each position has its own type:

```typescript
const row: [string, number] = ['admin', 3];
```

You will rarely write these. You will see them in places such as the Playwright config option `reporter: [['html', { open: 'never' }], ['list']]`, where each inner pair is a name plus optional settings. Just recognise them.

## 1.2.7 What is an object?

An **object** groups related values, each stored under a **name** (called a **property** or **key**). It is written in curly braces.

```typescript
const user = {
  email: 'demo@qatools.dev',
  password: 'secret',
  age: 30,
  isAdmin: false,
};
```

Each line is `name: value,`. This is very similar to JSON from Stage 0, with a few differences such as quotes around names being optional.

**Reading properties** with a dot:

```typescript
user.email;      // 'demo@qatools.dev'
user.isAdmin;    // false
```

**Changing a property:**

```typescript
user.age = 31;      // allowed even though user is const
```

Once more: `const user` stops you from doing `user = somethingElse`, but you can change what is inside.

Reading a property that does not exist (`user.phone`) is an **error in TypeScript**. In plain JavaScript it would quietly give `undefined`. This is a clear example of types protecting you.

## 1.2.8 Objects inside objects, and arrays inside objects

```typescript
const config = {
  baseUrl: 'https://playground.qatools.dev',
  timeouts: { action: 15000, navigation: 30000 },
  browsers: ['chromium', 'firefox'],
};

config.timeouts.action;    // 15000
config.browsers[0];        // 'chromium'
```

You read nested data by chaining dots and indexes, step by step. The `playwright.config.ts` file is exactly this: one big object with nested objects and arrays. After this lesson you can already read its shape, even though you cannot yet explain every option.

## 1.2.9 Describing the shape: `interface`

Writing a type for each property every time is tedious. An **interface** defines a reusable description of an object's shape, a template with names and types:

```typescript
interface ShopUser {
  email: string;
  password: string;
  age: number;
}
```

Now you can say a value **must match** that shape:

```typescript
const demoUser: ShopUser = {
  email: 'demo@qatools.dev',
  password: 'secret',
  age: 30,
};
```

TypeScript now checks the object against the template. All of these are errors:

```typescript
const bad1: ShopUser = { email: 'a@b.com', password: 'x' };            // age is missing
const bad2: ShopUser = { email: 'a@b.com', password: 'x', age: '30' }; // age should be a number
const bad3: ShopUser = { email: 'a@b.com', password: 'x', age: 30, extra: 1 };  // 'extra' is not in the template
```

Compare this with plain JavaScript, where all three would run and fail later.

An interface can be reused anywhere, including in arrays:

```typescript
const users: ShopUser[] = [
  { email: 'a@b.com', password: 'x', age: 20 },
  { email: 'c@d.com', password: 'y', age: 35 },
];
```

This is the foundation of **typed test data**. A list of users like this will later drive data-driven tests.

## 1.2.10 Optional properties: `?`

Sometimes a property may or may not be present. Add `?` after its name:

```typescript
interface ShopUser {
  email: string;
  password: string;
  displayName?: string;   // optional
}

const a: ShopUser = { email: 'a@b.com', password: 'x' };                          // fine
const b: ShopUser = { email: 'a@b.com', password: 'x', displayName: 'Alice' };    // also fine
```

When you read an optional property, its value might be `undefined`, so TypeScript makes you handle that. We cover this in Lesson 1.16.

## 1.2.11 `readonly` properties

`readonly` means "set once, never change afterwards":

```typescript
interface Credentials {
  readonly email: string;
  readonly password: string;
}

const creds: Credentials = { email: 'a@b.com', password: 'x' };
creds.email = 'other@b.com';    // ERROR: cannot assign to 'email' because it is a read-only property
```

This is a **compile-time** guard only: it exists to stop mistakes while you write code. This `readonly` is the same keyword you will see in page object classes later (Lesson 1.21).

## 1.2.12 `interface` and `type`: a first look

There is a second way to name a shape, called a **type alias**:

```typescript
type ShopUser = {
  email: string;
  password: string;
};
```

For plain object shapes, `interface` and `type` behave almost identically. They are compared properly in Lesson 1.17. For now:

- You will see both in real projects.
- Many teams use `interface` for object shapes and `type` for everything else (such as unions, coming in Lesson 1.4).
- Pick one style and be consistent.

## 1.2.13 Where you will see this in tests

```typescript
// A list of tags to run
const smokeTags: string[] = ['@smoke', '@login'];

// A typed test user
interface ShopUser {
  email: string;
  password: string;
}
const demoUser: ShopUser = { email: 'demo@qatools.dev', password: 'secret' };

// A list of pages to visit
const pages = ['/', '/shop', '/clinic'];
for (const path of pages) {
  console.log('Will visit', path);
}
```

Later these become `test(...)` calls, but the building blocks are what you just learned.

## Lesson 1.2 — Q&A with answers

**1. What is an array, and what is the index of its first item?**
An ordered list of values in square brackets. The first item is at index **0**.

**2. What does `tags.length` give for `['@smoke', '@login']`, and what is the index of the last item?**
`2`. The last item is at index `1` (that is `length - 1`).

**3. Why does `tags.push('x')` work on a `const` array?**
`const` only stops you from **reassigning the variable** (`tags = []`). It does not freeze the contents, so you can still add or change items.

**4. How would you declare an empty array of numbers, and why must you write the type?**
```typescript
const counts: number[] = [];
```
With no values to look at, TypeScript cannot infer what the array should hold, so you tell it.

**5. Write a loop that prints each item of `pages`.**
```typescript
for (const path of pages) {
  console.log(path);
}
```

**6. What is an object? How do you read one of its properties?**
A group of related values stored under names (properties). You read one with a dot: `user.email`.

**7. What happens in TypeScript if you read `user.phone` when `user` has no `phone` property?**
It is a **compile-time error**. In plain JavaScript it would silently be `undefined`. This is one of the main benefits of types.

**8. What is an interface, and what does it give you?**
A named template describing an object's shape (property names and types). It lets TypeScript check that any value claiming to be that shape has all the required properties, with the right types, and no unexpected extras.

**9. Which of these is an error for `interface ShopUser { email: string; password: string; }`, and why?**
- a) `{ email: 'a@b.com', password: 'x' }` is fine.
- b) `{ email: 'a@b.com' }` is an **error**: `password` is missing.
- c) `{ email: 'a@b.com', password: 123 }` is an **error**: `password` must be a string.

**10. What does `?` mean in `displayName?: string`?**
The property is **optional**. It may be missing, so its value can be `undefined`.

**11. What does `readonly` do on a property?**
After the object is created, you cannot assign a new value to that property. It is checked by TypeScript while you write, not at run time.

**12. In `const user = { age: 30 }`, is `user.age = 31` allowed? Is `user = { age: 31 }`?**
`user.age = 31` is **allowed** (you are changing something inside the object). `user = { age: 31 }` is an **error** (`const` cannot be reassigned).

**13. What is a tuple, and where might you see one in a Playwright project?**
An array with a fixed length where each position has its own type, such as `[string, number]`. You will see the shape in config options like `reporter: [['html', { open: 'never' }], ['list']]`.

## Lesson 1.2 — Practice

1. Create `const pages: string[]` with three paths. Loop over it with `for...of` and `console.log` each one. Then print `pages[5]`. What do you get?
2. Define `interface ShopUser` with `email: string`, `password: string`, and optional `displayName`. Create two valid users, then deliberately create three invalid ones (missing property, wrong type, extra property). Read each error message.
3. Make `email` `readonly` and try to change it.
4. Create a nested object like `config` from 1.2.8 and print `config.timeouts.navigation` and `config.browsers[1]`.
5. Using `prices.filter(p => p > 20)` from 1.2.5, filter an array of your own numbers. (It is fine if the arrow function still feels unfamiliar. It gets full coverage in Lesson 1.7.)

**Suggested answers**

1. `pages[5]` prints `undefined`, because there is no item at that index.
2. Missing property: the error names the missing property. Wrong type: the error says the type is not assignable. Extra property: the error says the property does not exist in the type.
3. The error says you cannot assign to `email` because it is a read-only property.
4. `config.timeouts.navigation` is `30000` and `config.browsers[1]` is `'firefox'`.
5. For `[5, 30, 22]` with `p > 20`, the result is `[30, 22]`.

---

# Stage 1 Part 1 — Mixed review (interview style)

Try answering aloud before reading the answers.

**1. What is the difference between `const` and `let`, and why is `const` the default?**
`const` cannot be reassigned, `let` can. Defaulting to `const` makes it obvious which values never change, and prevents accidental reassignment bugs.

**2. Does `const` make an object or array immutable?**
No. It only stops you from reassigning the variable. You can still change properties of an object or add items to an array. To block property changes you can use `readonly` (checked at compile time).

**3. What is type inference, and when do you write the type explicitly?**
Inference is TypeScript working out the type from the value. Write types explicitly when there is no initial value (such as an empty array), at function inputs and outputs, or to be stricter than inference.

**4. What is the difference between `=` and `===`?**
`=` assigns a value. `===` compares two values and gives `true` or `false`.

**5. How would you type a list of test users?**
Define an `interface` for one user, then use an array of it: `const users: ShopUser[] = [...]`.

**6. What does TypeScript protect you from that plain JavaScript does not?**
Wrong types (a string where a number is expected), missing or misspelled properties, and unexpected extra properties. These are caught in the editor before the tests run.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Array** | An ordered list of values, in square brackets |
| **Assignment** | Putting a value into a variable with `=` |
| **Boolean** | A type with only two values: `true` and `false` |
| **camelCase** | Naming style: first word lowercase, following words capitalized |
| **Comment** | Text in code that the computer ignores |
| **Compile-time** | Checked while writing code, before running it |
| **`const`** | Creates a variable that cannot be reassigned |
| **Index** | The position number of an item in an array, starting at 0 |
| **Inference** | TypeScript working out a type from a value |
| **Interface** | A named template describing an object's shape |
| **`let`** | Creates a variable that can be reassigned |
| **Method** | A built-in action attached to a value, used with a dot |
| **Number** | A type for whole or decimal numbers |
| **Object** | A group of related values stored under names |
| **Optional property** | A property marked `?` that may be missing |
| **Property** | A named value inside an object (also called a key) |
| **`readonly`** | Marks a property as not changeable after creation |
| **String** | A type for text |
| **Template string** | Text in backticks that can insert values with `${...}` |
| **Tuple** | An array with a fixed length and a specific type at each position |
| **Type** | A label describing what kind of value something is |
| **Type alias** | A name for a type, written with the `type` keyword |
| **Type annotation** | Writing the type yourself, like `: string` |
| **`undefined`** | The value meaning "nothing here" |
| **Variable** | A named box that holds a value |

---

*End of Stage 1, Part 1. Next: Lesson 1.3 — Functions.*