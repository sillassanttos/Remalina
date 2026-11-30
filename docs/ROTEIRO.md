# Roteiro

| Etapa | Entrega | Pronta quando | Situação |
|---|---|---|---|
| 1 | Documento, texto, estilos, alinhamento, linhas, caixas, PDF | Testes passam e os exemplos geram PDF correto | **Concluída** |
| 2 | Pré-visualização com zoom e navegação | A tela mostra o mesmo que o PDF | **Concluída** |
| 3 | HTML, TXT, imagens, faixas (grupo e total) e quebra de texto por palavra | Exemplos reproduzidos nas novas saídas | **Concluída** |
| 4 | EAN-13, EAN-8, Code 128, ITF, Code 39 e QR Code | Dígitos testados e leitura conferida em aparelho | **Concluída** |
| 5 | Impressora do Windows, ESC/POS, ESC/P e configuração de impressão | Cupom impresso em térmica; bytes ESC/P conferidos | **Concluída** |
| 6 | DANFE NFC-e a partir do XML autorizado | Conferido com XML de homologação | **Em conferência**: testado com XML fictício, inclusive um cupom em térmica; falta o de homologação ([roteiro](VALIDACAO.md#8-situação-do-danfe-nfc-e-etapa-6)) |
| 7 | DANFE NF-e a partir do XML autorizado | Idem, no leiaute vigente na data | **Em conferência**: A4 retrato testado só com XML fictício; falta o de homologação e a impressão em papel ([roteiro](VALIDACAO.md#9-situação-do-danfe-da-nf-e-etapa-7)) |
| 8 | Ícones, logotipo da empresa e exemplos mestre-detalhe | Itens da [lista da etapa 8](#etapa-8-ícones-logotipo-e-relatórios-complexos) concluídos | Pendente (mais adiante) |

## Etapa 8: ícones, logotipo e relatórios complexos

A numeração não obriga a ordem. A base dos itens com imagens e agrupamentos ficou pronta na etapa 3 (`Rel.Imagem` e
`Remalina.Faixas`); o exemplo "Catálogo" mostra o uso, mas não substitui os itens abaixo.

Visual:

- [x] Ícone do projeto (nos programas de exemplo e na janela de pré-visualização): ecursos\remalina.ico, desenhado por ecursos\gerar-icone.ps1 e compilado pelo compilar.cmd com o rcc32; conferido na barra de título da pré-visualização em 30/11/2026
- [x] Imagens em todos os botões da pré-visualização: ícones desenhados por código (Remalina.Preview.Imagens); conferidos na janela em 30/11/2026

Recursos de relatório:

- [x] Logotipo da empresa no relatório (já no exemplo "Catálogo", com `Rel.Imagem`; conferido no PDF em 30/11/2026)
- [x] Cabeçalho de página, rodapé de página e sumário (resumo ao final do relatório) (já em `Remalina.Faixas`, com
  testes e uso no "Catálogo"; conferido no PDF em 30/11/2026)

Exemplos, do mais simples ao mais completo:

- [x] Mestre-detalhe: pedido com vários itens e nota com vários itens (exemplos "Pedidos com vários itens" e "Notas com itens e impostos"; conferidos no TXT e no PDF em 30/11/2026)
- [x] Pedido com cálculos (por item e totais) (exemplo "Pedido com cálculos por item"; conferido no TXT e no PDF em 30/11/2026)
- [x] Nota com itens, impostos e totalizadores, sem valor fiscal (exemplo "Notas com itens e impostos"; conferida no PDF em 30/11/2026)
- [x] Vários níveis de detalhe (pai, filho, neto, bisneto e tataraneto), com totais em cada nível, cabeçalho, rodapé e
  sumário

Cuidados: ícones, imagens e logotipo próprios ou de licença compatível com a MIT; logotipo, empresas e valores
fictícios; a nota de exemplo não é um DANFE (etapas 6 e 7). O `.gitignore` ignora `*.res`, então o ícone precisa de um
arquivo de origem versionado.

## Princípios

- **Sem instalação na IDE.** Apenas units no *search path*.
- **Núcleo sem VCL**, para permitir outras plataformas no futuro.
- **Uma montagem, várias saídas:** todas leem o mesmo documento.
- **Nada acontece sem pedir:** imprimir será sempre uma chamada explícita.

## Observações para as próximas etapas

- **Saídas gráficas:** estender `TPintor` (`Remalina.Desenho`) em vez de repetir as regras.
- **Saídas em caracteres:** partir de `Remalina.Saida.Grade`.
- **Impressão:** o que depende do aparelho só vale depois da conferência em papel
  ([roteiro](VALIDACAO.md#7-situação-da-impressão-etapa-5)).
- **Fiscal:** a biblioteca apenas desenha o documento auxiliar. Não assina nem transmite. Conferir a nota técnica
  vigente antes de começar.
- **DANFE da NF-e:** ficaram para depois o modelo paisagem da NT 2026.010, o DANFE Simplificado (etiqueta e tipo 2),
  o quadro de local de retirada e entrega e o logotipo. A NT 2026.010 anuncia uma alteração para o QR Code e deixa
  o "Tipo de Regime de Apuração do IBS e da CBS" reservado até a publicação do campo.

## Ideias de primeiras contribuições

- Salvar em HTML e TXT também pela janela de pré-visualização
- Botão para imprimir na pré-visualização e janela de configuração de impressão
- Imagens (logotipo) em ESC/POS e códigos de barras gráficos em ESC/P
- DANFE da NF-e em paisagem e DANFE Simplificado
- Mais exemplos (recibo, etiqueta, régua para formulários)
