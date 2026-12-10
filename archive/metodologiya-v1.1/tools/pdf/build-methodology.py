#!/usr/bin/env python3
"""Build the two-page client guide. Needs reportlab and Cyrillic fonts."""
from pathlib import Path
import os
import shutil

from reportlab.pdfgen import canvas
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'output/pdf/aias-metodologiya.pdf'
OUT.parent.mkdir(parents=True, exist_ok=True)

def font_path(env, candidates):
    options = [os.environ[env]] if env in os.environ else candidates
    for item in options:
        if Path(item).is_file():
            return item
    raise SystemExit(f'Set {env} to a Cyrillic TrueType font.')

pdfmetrics.registerFont(TTFont('Body', font_path('AIAS_FONT_REGULAR', [
    '/System/Library/Fonts/Supplemental/Arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
])))
pdfmetrics.registerFont(TTFont('Strong', font_path('AIAS_FONT_BOLD', [
    '/System/Library/Fonts/Supplemental/Arial Bold.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
])))
pdfmetrics.registerFontFamily('Body', normal='Body', bold='Strong')

W, H = A4
INK = '#172B32'
MUTED = '#52656C'
TEAL = '#126B60'
PALE = '#EFF6F3'
LINE = '#CFDCD7'
BLUE = '#245D8B'
PAPER = '#FCFCF8'
C = canvas.Canvas(str(OUT), pagesize=A4, pageCompression=1)
C.setTitle('AIAS: что значит внедрить ИИ в бизнес')
C.setAuthor('Минас Саркисян / AIAS')
C.setSubject('Клиентская методология и адаптация AI-native SDLC Anthropic')

def rect(x, y, w, h, fill, stroke=None, radius=9):
    C.setFillColor(colors.HexColor(fill))
    C.setStrokeColor(colors.HexColor(stroke or fill))
    C.setLineWidth(.65)
    C.roundRect(x, H-y-h, w, h, radius, fill=1, stroke=bool(stroke))

def text(x, y, value, size=9, color=INK, bold=False):
    C.setFillColor(colors.HexColor(color))
    C.setFont('Strong' if bold else 'Body', size)
    C.drawString(x, H-y-size, value)

def para(x, y, w, value, size=9, leading=None, color=INK, max_h=None):
    style = ParagraphStyle('p', fontName='Body', fontSize=size,
                           leading=leading or size*1.34,
                           textColor=colors.HexColor(color))
    p = Paragraph(value, style)
    _, h = p.wrap(w, H)
    if max_h is not None and h > max_h + .1:
        raise ValueError(f'Text exceeds its box ({h:.1f}>{max_h}): {value}')
    p.drawOn(C, x, H-y-h)
    return h

def arrow(x1, y1, x2, y2, color=TEAL, width=1):
    C.setStrokeColor(colors.HexColor(color))
    C.setFillColor(colors.HexColor(color))
    C.setLineWidth(width)
    C.line(x1, H-y1, x2, H-y2)
    import math
    angle = math.atan2(y2-y1, x2-x1)
    path = C.beginPath()
    path.moveTo(x2, H-y2)
    for a in [angle+2.65, angle-2.65]:
        path.lineTo(x2+4.5*math.cos(a), H-(y2+4.5*math.sin(a)))
    path.close()
    C.drawPath(path, fill=1, stroke=0)

def step_title(x, y, number, title):
    rect(x, y, 20, 20, TEAL, radius=5)
    text(x+6.2, y+3.1, str(number), 10, '#FFFFFF', True)
    text(x+28, y+2, title, 12.5, bold=True)

# Page 1 explains the distinctions; page 2 retains the concise delivery map.
C.setFillColor(colors.HexColor(PAPER))
C.rect(0, 0, W, H, fill=1, stroke=0)
text(32, 25, 'AIAS  /  ПРОСТАЯ ТЕОРИЯ', 8.2, TEAL, True)
text(466, 25, 'webkoth.com', 8.2, MUTED)
text(32, 51, 'Что значит внедрить ИИ', 27, bold=True)
text(32, 82, 'в бизнес', 27, bold=True)
para(32, 125, 531,
     'Меняется конкретная работа: что приходит на вход, какой результат нужен, '
     'кто его проверяет и кто отвечает за ошибки. Разовый чат, создание приложения '
     'и ИИ внутри процесса дают разные результаты.', 10.1, leading=14, max_h=43)

for i, (tag, title, body) in enumerate([
    ('У СОТРУДНИКА', 'Помощь в работе',
     'Чат помогает разбирать документы и готовить ответы. Если это регулярная '
     'работа с правилами и проверкой, чат может быть частью внедрения. Автономия не обязательна.'),
    ('ПРИ СОЗДАНИИ', 'Разработка с ИИ',
     'Модель помогает сделать приложение, тесты и документы. Рабочая система '
     'может выполнять операции обычным кодом: модель при каждом запуске ей не нужна.'),
    ('ВНУТРИ ПРОЦЕССА', 'ИИ в исполнении',
     'Модель участвует в прогонах: извлекает поля, распознаёт речь, готовит текст '
     'или выбирает инструменты. Это конкретная часть бизнес-процесса.'),
]):
    x = 32+i*181
    rect(x, 184, 169, 130, '#FFFFFF', LINE)
    text(x+12, 196, tag, 7, TEAL, True)
    text(x+12, 214, title, 11, bold=True)
    para(x+12, 237, 145, body, 8.7, leading=11.4, max_h=70)

text(32, 332, 'Автоматизация может работать без ИИ', 16, bold=True)
para(32, 361, 531,
     'Загрузка продаж, расчёт выплаты и печать этикетки могут выполняться программой '
     'по фиксированным правилам. При одинаковых данных и версии правил ожидаем одинаковый '
     'результат. ИИ мог помочь написать программу, но не участвовать в её расчётах. '
     'Распознавание речи, наоборот, остаётся ИИ даже при локальном запуске по расписанию.',
     9.5, leading=13, max_h=55)

for i, (title, chain, caption) in enumerate([
    ('Маршрут задан кодом', 'Расписание → загрузка → расчёт → отчёт', 'Последовательность известна заранее.'),
    ('Инструменты выбирает агент', 'Вопрос → агент → инструмент → результат', 'Агент читает результат и выбирает следующий вызов.'),
]):
    x = 32+i*271
    rect(x, 431, 260, 75, PALE if i else '#FFFFFF', LINE)
    text(x+12, 442, title, 10.5, TEAL, True)
    para(x+12, 463, 236, chain, 8.5, max_h=13)
    para(x+12, 484, 236, caption, 7.4, color=MUTED, max_h=20)

text(32, 525, 'Примеры из нашей практики', 16, bold=True)
examples = [
    ('Финансовое приложение',
     'Coding-агент помогает специалисту развивать приложение. В работе код ведёт заявки '
     'и маршрут согласования; человек утверждает платёж.'),
    ('Сверка выплат и прибыль',
     'Программа загружает отчёты площадок и считает по установленным правилам. '
     'Это автоматизация; для самого расчёта модель не требуется.'),
    ('Коннектор маркетплейсов',
     'Модель выбирает запросы и объясняет данные. Коннектор проверяет доступ и '
     'выполняет операции. Агентное управление сочетается с программными инструментами.'),
    ('Протокол созвона',
     'Модель распознаёт речь; LLM выделяет решения и задачи. Человек проверяет '
     'договорённости. Код передаёт утверждённый результат в трекер.'),
]
for i, (title, body) in enumerate(examples):
    y = 558+i*47
    text(32, y, title, 9.1, TEAL, True)
    para(198, y, 365, body, 9, leading=12, max_h=38)

rect(32, 754, 531, 51, PALE, radius=7)
para(44, 764, 507,
     '<b>Агент может запускать детерминированный процесс, но не менять его обязательные правила.</b> '
     'Формулы, права, лимиты и утверждения закрепляем в программе. '
     'Правильный инструмент не исправит неверно выбранный агентом период или источник.',
     8.6, leading=11.5, max_h=36)
text(32, 818, 'v1.1 · 16.10.2026   Основные различия · 1 / 2   Основания: AIAS и документация проектов', 6.7, MUTED)
C.showPage()

C.setFillColor(colors.HexColor(PAPER))
C.rect(0, 0, W, H, fill=1, stroke=0)
text(32, 25, 'AIAS  /  МЕТОДОЛОГИЯ АВТОМАТИЗАЦИИ', 8.2, TEAL, True)
text(466, 25, 'webkoth.com', 8.2, MUTED)
C.linkURL('https://webkoth.com/standard', (462, H-38, 563, H-23), relative=0)
text(32, 46, 'От задачи бизнеса', 27, bold=True)
text(32, 77, 'до работающей системы', 27, bold=True)
para(33, 117, 520,
     'Разбираем один процесс, выбираем исполнителей его шагов, запускаем решение '
     'и проверяем пользу на реальной работе.', 10.2, max_h=29)

labels = ['Разбираем', 'Выбираем', 'Собираем', 'Проверяем', 'Запускаем', 'Улучшаем']
for i, label in enumerate(labels):
    x = 32+i*89
    rect(x, 155, 79, 25, TEAL if i==2 else PALE, radius=5)
    text(x+7, 161, label, 8.5, '#FFFFFF' if i==2 else TEAL, True)
    if i < 5:
        arrow(x+81, 167.5, x+87, 167.5)

rect(32, 193, 259, 127, '#FFFFFF', LINE)
step_title(45, 206, 1, 'Разбираем работу')
para(45, 237, 231,
     'Показываете текущую работу или пилот. Фиксируем владельца, данные, правила, '
     'пример правильного результата и цену ошибки.', 9.2, max_h=52)
para(45, 291, 231, '<b>На выходе:</b> паспорт процесса и замер «до».', 9, color=TEAL, max_h=24)

rect(303, 193, 260, 127, '#FFFFFF', LINE)
step_title(316, 206, 2, 'Выбираем исполнителя')
para(316, 237, 232,
     'Убираем лишнее. Проверяем данные, доступы и готовые решения. '
     '<b>Каждый шаг:</b> человек, помощник, программа, LLM-шаг или агент.', 9.2, max_h=52)
para(316, 291, 232, '<b>На выходе:</b> карта шагов, приоритет и критерии успеха.', 9, leading=12, color=TEAL, max_h=24)

rect(32, 332, 531, 180, PALE, LINE)
step_title(45, 345, 3, 'Собираем приложение или сервис')
para(45, 374, 500,
     'Если нужна разработка, идём по циклу <b>AI-native SDLC</b> из Claude Academy [1]. '
     'Языковая модель (LLM) помогает на всех стадиях; смысл и выпуск проверяют люди.', 9.2, max_h=28)

stages = [
    ('Постановка', 'что нужно и зачем', 'intent.md'),
    ('Проектирование', 'как должно работать', 'spec.md'),
    ('Сборка', 'план, код и тесты', 'plan.md + код'),
    ('Проверки', 'качество и ошибки', 'тесты + оценки LLM'),
    ('Выпуск', 'ревью и разрешение', 'версия'),
    ('Поддержка', 'метрики и инциденты', 'новая задача'),
]
box_w = 76
gap = 7.2
for i, (title, desc, artifact) in enumerate(stages):
    x = 45+i*(box_w+gap)
    rect(x, 410, box_w, 61, '#FFFFFF', LINE, radius=6)
    text(x+6, 418, title, 7.7, TEAL, True)
    para(x+6, 433, box_w-12, desc, 7.3, leading=9.5, max_h=20)
    para(x+6, 456, box_w-12, artifact, 6.5, color=MUTED, max_h=15)
    if i < 5:
        arrow(x+box_w+1, 440, x+box_w+gap-1, 440, width=.8)

# Close the lifecycle visibly: maintain -> new intent.
C.setStrokeColor(colors.HexColor(TEAL))
C.setLineWidth(.8)
C.line(499, H-473, 499, H-484)
C.line(499, H-484, 83, H-484)
arrow(83, 484, 83, 474, width=.8)
rect(164, 478, 245, 13, PALE, radius=0)
text(175, 478, 'Результаты эксплуатации возвращаются в постановку', 7.5, TEAL)
text(45, 496, 'На выходе: проверяемая версия и история решений.', 8.3, TEAL, True)

for i, (title, description, result) in enumerate([
    ('Проверяем', 'Обычные случаи, ошибки, доступы и сбои. Для LLM - примеры с известным ответом.',
     'Результаты проверок и готовность.'),
    ('Запускаем', 'Ограниченный запуск. Владелец, журнал, оповещения, лимиты, остановка и восстановление.',
     'Работающий процесс и инструкция.'),
    ('Улучшаем', 'Сравниваем время, качество и полную стоимость до/после. Исправляем, расширяем или останавливаем.',
     'Замер «после» и следующий шаг.'),
]):
    x = 32+i*181
    rect(x, 524, 169, 125, '#FFFFFF', LINE)
    step_title(x+11, 536, i+4, title)
    para(x+11, 568, 147, description, 8.65, leading=11.8, max_h=60)
    para(x+11, 625, 147, f'<b>{result}</b>', 8, color=TEAL, max_h=22)

text(32, 664, 'КТО ЗА ЧТО ОТВЕЧАЕТ', 8, TEAL, True)
roles = [
    ('Ваш специалист', 'Правила бизнеса, примеры и приёмка.'),
    ('Языковая модель (LLM)', 'Черновики, извлечение, помощь с кодом и тестами.'),
    ('Инженер', 'Архитектура, доступы, проверки и выпуск.'),
]
for i, (title, desc) in enumerate(roles):
    x = 32+i*181
    text(x, 682, title, 10.4, bold=True)
    para(x, 699, 166, desc, 8.5, color=MUTED, max_h=27)

rect(32, 736, 531, 42, '#EAF0F7', radius=7)
text(44, 743, 'ПРИМЕР: СЧЁТ ИЗ ПИСЬМА', 7.5, BLUE, True)
para(44, 758, 506,
     'Программа получает письмо → LLM извлекает поля → код проверяет → человек утверждает платёж.',
     8.4, color=BLUE, max_h=12)

para(32, 790, 531,
     '<b>LLM при создании системы и LLM внутри процесса - два отдельных решения.</b> '
     'Необратимое утверждает человек. Права обеспечивает код. Эффект подтверждается замером.',
     7.6, leading=10, color=MUTED, max_h=22)
text(32, 818, 'v1.1 · 2 / 2   [1] Claude Academy / AI-native SDLC   [2] DORA 2025   Основания: AIAS', 6.7, MUTED)
C.linkURL('https://academy.claude.com/courses/ai-native-sdlc-playbook', (132,H-828,343,H-816), relative=0)
C.linkURL('https://cloud.google.com/blog/products/ai-machine-learning/announcing-the-2025-dora-report', (350,H-828,418,H-816), relative=0)
C.linkURL('https://github.com/webkoth/ai-automation-standard', (432,H-828,563,H-816), relative=0)
C.showPage()
C.save()
shutil.copyfile(OUT, ROOT/'guide/metodologiya-na-odnoy-stranice.pdf')
print(OUT)
