# Fence fixture notes

Reference file of the `stray-fence` fixture. The blocks under "Safe
patterns" are legitimate and must never fail check 20. In the fail tree a
stray four-backtick line under "Incident shape" swallows a heading; the
pass tree omits that one line.

## Safe patterns

A four-backtick fence wraps markdown that itself contains a three-backtick
block. The inner fence is content, not a closer:

````markdown
## Example

```bash
# a single-hash comment inside the example; not a heading
export FOO=1
```
````

A labeled fence never trips the heading rule, whatever its label: this
yaml block shows a SKILL.md template whose `## Template heading` is
example content:

```yaml
---
name: template
---

## Template heading

1. [Step 1]
```

A plain bash block may carry `#` comment lines of its own:

```bash
# install nothing: this is a fixture
# a single hash followed by a space is a comment, not a heading
true
```

A tilde fence closes only on tildes, so a backtick line inside it is
content:

~~~text
```
# content of the tilde block
~~~

## Incident shape

The section below is real prose with a real heading. The fail tree adds a
stray four-backtick line right above that heading (the 2026-07-14
website-launch shape); the pass tree omits it.

````

## Heading after where the stray fence sits

1. A pitfall that must render as a numbered list item.
2. Another pitfall with a code sample:

```bash
echo "fixture"
```

Closing prose.
