---
description: Ativa continuidade de contexto (compactação + retomada da tarefa)
---

!`bash ~/.config/opencode/scripts/unlimitedtokens.sh enable`

O modo de continuidade está ativo: compactação automática em background, 30k tokens recentes preservados
e buffer de 10% do contexto. Regras para esta sessão:

- Não reinicie a tarefa; retome exatamente do último ponto concluído.
- Se o contexto foi compactado, trate o resumo (Objetivo / Next Move) como fonte de verdade.
- Isto não cria cota nem tokens gratuitos: mantém a sessão viva dentro do limite do provedor,
  reduzindo perda de contexto por compactação.
- Se houver trabalho pendente, continue executando; caso contrário, aguarde a próxima instrução.
