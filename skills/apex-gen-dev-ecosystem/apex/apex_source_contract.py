"""Read the line-oriented APEXlang subset used by the canonical app.

This acceptance reader is deliberately strict; SQLcl remains the compiler.
Unsupported syntax fails the check instead of silently dropping a requirement.
"""
import json
import re
from textwrap import dedent


def scalar(value):
    value=value.strip()
    if value.startswith('"'):
        return json.loads(value)
    if value in ('true','false'):
        return value=='true'
    if re.fullmatch(r'-?\d+',value):
        return int(value)
    return value


def parse(text):
    lines=iter(text.splitlines())

    def block(ending=None):
        data={}
        for raw in lines:
            line=raw.strip()
            if not line or line.startswith('//'):
                continue
            if ending and line==ending:
                return data
            match=re.fullmatch(r'([\w-]+)\s+(.+?)\s*\(',line)
            if match:
                key=match[1]+':'+str(scalar(match[2]))
                value=block(')')
            else:
                match=re.fullmatch(r'([\w-]+)(?::)?\s*\{',line)
                if match:
                    key=match[1];value=block('}')
                else:
                    match=re.fullmatch(r'([\w-]+):\s*(.*)',line)
                    if not match:
                        raise ValueError('Unsupported canonical APEXlang syntax')
                    key, value=match[1],match[2]
                    if value=='[':
                        value=[]
                        for item in lines:
                            if item.strip()==']':
                                break
                            if item.strip():value.append(scalar(item))
                        else:
                            raise ValueError('Unterminated APEXlang array')
                    elif not value or value.startswith('```'):
                        opening=value or next(lines,'').strip()
                        if not opening.startswith('```'):
                            raise ValueError('Expected a multiline APEXlang value')
                        value=[]
                        for item in lines:
                            if item.strip()=='```':break
                            value.append(item)
                        else:
                            raise ValueError('Unterminated APEXlang multiline value')
                        value=dedent('\n'.join(value)).rstrip()
                    else:
                        value=scalar(value)
            if key in data:
                if isinstance(data[key],dict) and isinstance(value,dict):
                    data[key].update(value)
                else:
                    raise ValueError('Duplicate canonical APEXlang property')
            else:
                data[key]=value
        if ending:
            raise ValueError('Unterminated APEXlang block')
        return data
    return block()


def check_fields(node, requirements, defaults=None):
    for path, expected in requirements.items():
        actual=node
        for key in path.split('/'):
            actual=actual.get(key) if isinstance(actual,dict) else None
        if actual is None and defaults and path in defaults:
            actual=defaults[path]
        if isinstance(expected,list) and not isinstance(actual,list):
            actual=[actual]
        if actual != expected:
            raise ValueError(f'Source contract mismatch: {path}; expected {expected!r}')
