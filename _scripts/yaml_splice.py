#!/usr/bin/env python3
"""Replace one mapping value in a YAML document, leaving the rest as it is.

Usage: yaml_splice.py <file> <key>[.<key>...] < value.json

Prints the document with the mapping entry at that path replaced by YAML
rendered from the JSON read from stdin. Everything outside that entry is
preserved byte for byte, comments included. The new value is written in the
two-space block style Skillshare uses for config.yaml.

Exits 1 when the path does not name an existing mapping entry.
"""

import json
import re
import sys

YAML_LITERAL_RE = re.compile(
    r"^(?:"
    r"true|false|yes|no|on|off|y|n|null|~|"
    r"[+-]?(?:0|[1-9][0-9_]*)|"
    r"[+-]?0o[0-7_]+|"
    r"[+-]?0x[0-9a-fA-F_]+|"
    r"[+-]?(?:[0-9][0-9_]*\.[0-9_]*|\.[0-9_]+)(?:[eE][+-]?[0-9]+)?|"
    r"[+-]?[0-9][0-9_]*[eE][+-]?[0-9]+|"
    r"[+-]?\.(?:inf|nan)"
    r")$",
    re.IGNORECASE,
)
PLAIN_KEY_RE = re.compile(r"^[A-Za-z0-9_.-]+$")
INDICATOR_STARTS = set(",[]{}#&*!|>'\"%@`")


def leading_spaces(line):
    return len(line) - len(line.lstrip(" "))


def is_blank_or_comment(line):
    stripped = line.strip()
    return stripped == "" or stripped.startswith("#")


def strip_inline_comment(rest):
    """Return text before an unquoted inline # comment, stripped."""
    in_single = False
    in_double = False
    escaped = False
    for index, ch in enumerate(rest):
        if escaped:
            escaped = False
            continue
        if in_double:
            if ch == "\\":
                escaped = True
            elif ch == '"':
                in_double = False
            continue
        if in_single:
            if ch == "'":
                in_single = False
            continue
        if ch == '"':
            in_double = True
        elif ch == "'":
            in_single = True
        elif ch == "#" and (index == 0 or rest[index - 1] in (" ", "\t")):
            return rest[:index].strip()
    return rest.strip()


def find_key_range(lines, start, end, indent, key):
    """Return (key_line, block_end, inline_value) for key at indent."""
    prefix = " " * indent + key + ":"
    found = None
    for index in range(start, end):
        line = lines[index]
        if is_blank_or_comment(line):
            continue
        if leading_spaces(line) != indent:
            continue
        if not line.startswith(prefix):
            continue
        after = line[len(prefix) :].rstrip("\r\n")
        if after != "" and after[0] not in (" ", "\t"):
            continue
        if found is not None:
            raise ValueError(f"duplicate key {key}")
        block_end = index + 1
        while block_end < end:
            nxt = lines[block_end]
            if is_blank_or_comment(nxt):
                block_end += 1
                continue
            if leading_spaces(nxt) <= indent:
                break
            block_end += 1
        while block_end > index + 1:
            tail = lines[block_end - 1]
            if tail.strip() == "":
                block_end -= 1
            elif tail.lstrip().startswith("#") and leading_spaces(tail) <= indent:
                block_end -= 1
            else:
                break
        found = (index, block_end, strip_inline_comment(after))
    if found is None:
        raise KeyError(key)
    return found


def find_path(lines, path):
    """Return (key_line, block_end, indent, leaf_key) for dotted path."""
    keys = path.split(".")
    start = 0
    end = len(lines)
    indent = 0
    for step, key in enumerate(keys):
        key_line, block_end, inline_value = find_key_range(
            lines, start, end, indent, key
        )
        if step == len(keys) - 1:
            return key_line, block_end, indent, key
        if inline_value != "":
            raise KeyError(path)
        child_indent = None
        for index in range(key_line + 1, block_end):
            if not is_blank_or_comment(lines[index]):
                child_indent = leading_spaces(lines[index])
                break
        if child_indent is None or child_indent <= indent:
            raise KeyError(path)
        start = key_line + 1
        end = block_end
        indent = child_indent
    raise KeyError(path)


def needs_quotes(text):
    if text == "" or text[0] in (" ", "\t") or text[-1] in (" ", "\t"):
        return True
    if text in ("-", "?", ":", "---", "..."):
        return True
    if text[0] in INDICATOR_STARTS:
        return True
    if len(text) >= 2 and text[0] in ("-", "?", ":") and text[1] in (" ", "\t"):
        return True
    if ": " in text or ":\t" in text or " #" in text or "\t#" in text:
        return True
    if text.endswith(":"):
        return True
    if YAML_LITERAL_RE.match(text):
        return True
    for ch in text:
        if ord(ch) < 0x20 or ch == "\x7f":
            return True
    return False


def format_scalar(value):
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, str):
        return json.dumps(value) if needs_quotes(value) else value
    raise TypeError(f"unsupported scalar: {type(value).__name__}")


def format_key(key):
    if PLAIN_KEY_RE.match(key) and not YAML_LITERAL_RE.match(key):
        return key
    return json.dumps(key)


def is_inline(value):
    return not isinstance(value, (dict, list)) or len(value) == 0


def format_inline(value):
    if isinstance(value, dict):
        return "{}"
    if isinstance(value, list):
        return "[]"
    return format_scalar(value)


def render_block(value, indent):
    pad = " " * indent
    out = []
    if isinstance(value, dict):
        for key, item in value.items():
            k = format_key(key)
            if is_inline(item):
                out.append(f"{pad}{k}: {format_inline(item)}\n")
            else:
                out.append(f"{pad}{k}:\n")
                out.extend(render_block(item, indent + 2))
        return out
    if isinstance(value, list):
        for item in value:
            if is_inline(item):
                out.append(f"{pad}- {format_inline(item)}\n")
            elif isinstance(item, dict):
                first = True
                for key, sub in item.items():
                    k = format_key(key)
                    prefix = f"{pad}- " if first else f"{pad}  "
                    first = False
                    if is_inline(sub):
                        out.append(f"{prefix}{k}: {format_inline(sub)}\n")
                    else:
                        out.append(f"{prefix}{k}:\n")
                        out.extend(render_block(sub, indent + 4))
            else:
                out.append(f"{pad}-\n")
                out.extend(render_block(item, indent + 2))
        return out
    raise TypeError(f"expected mapping or sequence, got {type(value).__name__}")


def render_entry(key, value, indent):
    pad = " " * indent
    k = format_key(key)
    if is_inline(value):
        return [f"{pad}{k}: {format_inline(value)}\n"]
    return [f"{pad}{k}:\n", *render_block(value, indent + 2)]


def main(arguments):
    if len(arguments) != 2:
        sys.stderr.write(
            "usage: yaml_splice.py <file> <key>[.<key>...] < value.json\n"
        )
        return 2

    file_path, key_path = arguments
    try:
        with open(file_path, encoding="utf-8") as handle:
            lines = handle.readlines()
    except OSError as error:
        sys.stderr.write(f"yaml_splice.py: {error}\n")
        return 1

    try:
        value = json.load(sys.stdin)
    except json.JSONDecodeError as error:
        sys.stderr.write(f"yaml_splice.py: invalid JSON on stdin: {error}\n")
        return 1

    try:
        key_line, block_end, indent, leaf_key = find_path(lines, key_path)
    except (KeyError, ValueError) as error:
        sys.stderr.write(f"yaml_splice.py: no key {key_path} ({error})\n")
        return 1

    replacement = render_entry(leaf_key, value, indent)
    result = lines[:key_line] + replacement + lines[block_end:]
    sys.stdout.write("".join(result))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
