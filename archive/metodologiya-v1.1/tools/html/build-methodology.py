#!/usr/bin/env python3
"""Produce an offline HTML page with its PDF and canonical LLM text embedded."""
from pathlib import Path
import base64
import html

ROOT = Path(__file__).resolve().parents[2]
template = (ROOT / 'tools/html/metodologiya.template.html').read_text(encoding='utf-8')
instruction = (ROOT / 'guide/metodologiya.llm.txt').read_text(encoding='utf-8')
pdf = (ROOT / 'guide/metodologiya-na-odnoy-stranice.pdf').read_bytes()
if not pdf.startswith(b'%PDF-'):
    raise SystemExit('The methodology PDF is missing or invalid.')
for token, value in {
    '{{LLM_INSTRUCTION}}': html.escape(instruction, quote=False),
    '{{PDF_BASE64}}': base64.b64encode(pdf).decode('ascii'),
}.items():
    if template.count(token) != 1:
        raise SystemExit(f'Expected exactly one {token} placeholder.')
    template = template.replace(token, value)
out = ROOT / 'guide/metodologiya.html'
out.write_text(template, encoding='utf-8')
print(out)
