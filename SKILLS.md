# Skills disponíveis no Claude Code

Invoque com `/<nome-da-skill>` ou peça diretamente o que precisa.

## Código e revisão
| Skill | Descrição |
|---|---|
| `code-review` | Revisa o diff atual, PR, branch ou caminho em busca de bugs. Aceita nível de esforço (low, medium, high, xhigh, max, ultra), `--comment`, `--fix` e `--max-findings`. |
| `simplify` | Revisa o código alterado (reuso, simplificação, eficiência) e aplica as correções. |
| `security-review` | Revisão de segurança completa das mudanças pendentes na branch. |
| `init` | Cria um `CLAUDE.md` com a documentação da base de código. |
| `run` | Executa o app do projeto para confirmar que uma mudança funciona de verdade. |
| `claude-api` | Referência da API Claude / SDK Anthropic (modelos, parâmetros, streaming, tool use, caching). |

## Configuração do Claude Code
| Skill | Descrição |
|---|---|
| `update-config` | Configura `settings.json`: hooks, permissões, variáveis de ambiente. |
| `keybindings-help` | Personaliza atalhos de teclado (`~/.claude/keybindings.json`). |
| `fewer-permission-prompts` | Analisa o histórico e adiciona uma allowlist para reduzir pedidos de permissão. |
| `plugin-authoring` | Cria mods: painéis, status line, toasts, comandos e hooks. |

## Automação e agendamento
| Skill | Descrição |
|---|---|
| `loop` | Executa um prompt ou comando em intervalo recorrente. |
| `schedule` | Cria e gerencia agentes agendados na nuvem (rotinas, cron). |

## Artifacts e visualização
| Skill | Descrição |
|---|---|
| `artifact-design` | Fundamentos de design para Artifacts. |
| `artifact-diagramming` | Diagramas em SVG inline para Artifacts. |
| `artifact-capabilities` | Capacidades de runtime (dados ao vivo, estado compartilhado, arquivos etc.). |
| `dataviz` | Gráficos, dashboards e visualizações de dados consistentes e acessíveis. |

## Navegador e computador
| Skill | Descrição |
|---|---|
| `claude-in-chrome` | Automatiza o Chrome: cliques, formulários, screenshots, logs do console. |
| `anthropic-skills:chrome-browser` | Guia de uso da extensão Claude in Chrome. |
| `anthropic-skills:built-in-browser` | Guia do navegador embutido no app desktop. |
| `anthropic-skills:computer-use` | Controle de apps no computador via screenshots, cliques e digitação. |

## Documentos e arquivos
| Skill | Descrição |
|---|---|
| `anthropic-skills:docs` | Documentos editáveis e compartilháveis (relatórios, propostas, guias). |
| `anthropic-skills:docx` | Cria e edita arquivos Word (.docx / .dotx). |
| `anthropic-skills:pptx` | Cria e edita apresentações PowerPoint (.pptx / .potx). |
| `anthropic-skills:xlsx` | Cria, edita e limpa planilhas (.xlsx, .csv, .tsv). |
| `anthropic-skills:pdf` | Lê, mescla, divide, preenche e cria PDFs, com OCR. |
| `anthropic-skills:google-workspace` | Cria e altera Google Docs, Sheets e Slides. |

## Pesquisa e outros
| Skill | Descrição |
|---|---|
| `anthropic-skills:deep-research` | Pesquisa em múltiplas fontes com relatório sintetizado. |
| `anthropic-skills:skill-creator` | Cria, melhora e avalia skills. |
| `anthropic-skills:import-memory` | Importa memória exportada de outro assistente de IA. |
| `anthropic-skills:morning` | Gera o resumo matinal como artifact ou rotina diária. |
