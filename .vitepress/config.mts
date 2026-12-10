import { defineConfig } from 'vitepress'
import { withMermaid } from 'vitepress-plugin-mermaid'

// Сайт собирается из тех же markdown-файлов, что лежат в репозитории:
// канонический дом это репозиторий, сайт его отрендеренная витрина.
// README каждого каталога становится index-страницей раздела (rewrites),
// схема, PDF и YAML-шаблон копируются в public скриптом docs:assets.
// Диаграммы в спеке записаны mermaid-фенсами: их рендерит и GitHub, и сайт.
export default withMermaid(defineConfig({
  lang: 'ru-RU',
  title: 'AIAS',
  description:
    'Стандарт автоматизации задач: кому отдать шаг процесса. Программе, конвейеру с ИИ-шагом, агенту, человеку с помощником или никому.',
  base: '/ai-automation-standard/',
  lastUpdated: true,

  // internal/ не в git, но существует локально — в сборку попадать не должен.
  // archive/ хранит заменённые версии страниц: в git есть, на сайте не нужны.
  srcExclude: ['internal/**', 'aias-audits/**', 'archive/**', 'node_modules/**'],

  rewrites: {
    'README.md': 'index.md',
    'library/README.md': 'library/index.md',
    'guide/README.md': 'guide/index.md',
    'templates/README.md': 'templates/index.md',
    'diagrams/README.md': 'diagrams/index.md',
    'stack/README.md': 'stack/index.md',
    'playbooks/README.md': 'playbooks/index.md',
    'tools/README.md': 'tools/index.md',
  },

  // Ссылки на файлы-ассеты (не страницы): интерактивная схема, PDF гида,
  // YAML-шаблон карточки. Они отдаются из public как есть.
  ignoreDeadLinks: [/\.(ya?ml|pdf)$/, /metodologiya\.html$/, /verdikt-komu-otdat-shag/, /verdikt\.workflow\.json$/],

  themeConfig: {
    nav: [
      { text: 'Спецификация', link: '/spec/AIAS-00-yadro' },
      { text: 'Гид владельца', link: '/guide/gid-vladelca-v1.2' },
      { text: 'Библиотека', link: '/library/' },
      { text: 'Вердикт онлайн', link: 'https://webkoth.com/ru/standard/verdict' },
    ],

    sidebar: [
      {
        text: 'Стандарт',
        items: [
          { text: 'Обзор', link: '/' },
          { text: 'Схема вердикта', link: '/diagrams/' },
          { text: 'История версий', link: '/CHANGELOG' },
          { text: 'Лицензия', link: '/LICENSE' },
        ],
      },
      {
        text: 'Спецификация',
        items: [
          { text: 'AIAS-00 · Ядро', link: '/spec/AIAS-00-yadro' },
          { text: 'AIAS-01 · Роли и автономия', link: '/spec/AIAS-01-roli-i-avtonomiya' },
          { text: 'AIAS-02 · Манифест ИИ-шага', link: '/spec/AIAS-02-manifest-ii-shaga' },
          { text: 'AIAS-03 · Шлюзы и маршрутизация', link: '/spec/AIAS-03-shlyuzy-i-marshrutizaciya' },
          { text: 'AIAS-04 · HITL и контур production', link: '/spec/AIAS-04-hitl-i-kontur-production' },
          { text: 'AIAS-05 · Жизненный цикл', link: '/spec/AIAS-05-zhiznennyy-cikl' },
        ],
      },
      {
        text: 'Гид владельца',
        items: [
          { text: 'ИИ на маркетплейсах (5 минут)', link: '/guide/metodologiya.html' },
          { text: 'Лестница стадий (10 минут)', link: '/guide/lestnica-stadiy' },
          { text: 'Лестница: кейс одной компании', link: '/guide/lestnica-keys' },
          { text: 'Гид v1.2 (40 минут)', link: '/guide/gid-vladelca-v1.2' },
        ],
      },
      {
        text: 'Библиотека процессов',
        collapsed: true,
        items: [
          { text: 'Обзор библиотеки', link: '/library/' },
          { text: '01 · Заявки на оплату', link: '/library/01-zayavki-na-oplatu' },
          { text: '02 · Сверка выплат маркетплейса', link: '/library/02-sverka-vyplat-marketpleysa' },
          { text: '03 · Маржинальность по кабинетам', link: '/library/03-marzhinalnost-po-kabinetam' },
          { text: '04 · Печать этикеток и PDF', link: '/library/04-pechat-etiketok-i-pdf' },
          { text: '05 · Карточки товара и SEO', link: '/library/05-kartochki-tovara-i-seo' },
          { text: '06 · Учёт ИТ-инфраструктуры', link: '/library/06-uchet-it-infrastruktury' },
          { text: '07 · Снимок продаж → витрины', link: '/library/07-snimok-prodazh-vitriny' },
          { text: '08 · Дайджест рекламы и ставки', link: '/library/08-daydzhest-reklamy-i-stavki' },
          { text: '09 · Транскрибация созвона', link: '/library/09-transkribaciya-sozvona' },
          { text: '10 · Онбординг сотрудника', link: '/library/10-onbording-sotrudnika' },
          { text: '11 · Триаж лидов', link: '/library/11-triazh-lidov' },
          { text: '12 · Ответы на отзывы', link: '/library/12-otvety-na-otzyvy' },
          { text: '13 · Счёт из письма → заявка', link: '/library/13-schet-iz-pisma-v-zayavku' },
          { text: '14 · Контроль дебиторки', link: '/library/14-kontrol-debitorki' },
          { text: '15 · Триаж почты', link: '/library/15-triazh-pochty' },
        ],
      },
      {
        text: 'Шаблоны',
        items: [
          { text: 'Обзор шаблонов', link: '/templates/' },
          { text: 'Паспорт задачи', link: '/templates/pasport-zadachi' },
          { text: 'Спецификация ИИ-шага', link: '/templates/spec-ii-shaga' },
          { text: 'Контур production', link: '/templates/kontur-production' },
        ],
      },
      {
        text: 'Применение',
        items: [
          { text: 'Вердикт за 30 минут', link: '/playbooks/verdikt-za-30-minut' },
          { text: 'Скилл /task-verdict', link: '/tools/skill-task-verdict/SKILL' },
          { text: 'Скилл /infra-audit', link: '/tools/skill-infra-audit/SKILL' },
        ],
      },
      {
        text: 'Стек',
        items: [
          { text: 'Референсный стек', link: '/stack/referencnyy-stek' },
          { text: 'Альтернативы по формам', link: '/stack/alternativy' },
        ],
      },
    ],

    socialLinks: [{ icon: 'github', link: 'https://github.com/webkoth/ai-automation-standard' }],

    search: { provider: 'local' },

    outline: { label: 'На этой странице', level: [2, 3] },
    docFooter: { prev: 'Назад', next: 'Дальше' },
    lastUpdatedText: 'Обновлено',
    darkModeSwitchLabel: 'Тема',
    sidebarMenuLabel: 'Меню',
    returnToTopLabel: 'Наверх',

    footer: {
      message: 'CC BY-NC-SA 4.0 · свободно для некоммерческого использования с указанием источника',
      copyright: '© 2026 Минас Саркисян · webkoth.com/standard',
    },
  },

  mermaid: {
    theme: 'neutral',
  },
}))
