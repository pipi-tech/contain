# grammar notation

contain docs use a small grammar notation.

| Notation | Meaning | Example | User Supplies |
|---|---|---|---|
| `<value>` | Required dynamic value | `<target>` | yes |
| `[value]` | Optional value | `[name]` | maybe |
| `{a|b|c}` | One allowed choice | `{start|stop|status}` | one of the choices |
| `...` | Repeat or remaining args | `<command> [args...]` | as needed |

Examples:

```text
contain status <target>
```

means:

```text
contain status red.beam
contain status kali-linux
```

```text
contain snap <target> [name]
```

means:

```text
contain snap red.beam
contain snap red.beam before-upgrade
```

```text
contain list {target|engine|snap|plugin|targetSession}
```

means one of:

```text
contain list target
contain list engine
contain list snap
contain list plugin
contain list targetSession
```
