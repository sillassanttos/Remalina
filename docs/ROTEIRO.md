# Roteiro

| Etapa | Entrega | Pronta quando | Situação |
|---|---|---|---|
| 1 | Documento, texto, estilos, alinhamento, linhas, caixas, PDF | Testes passam e os exemplos geram PDF correto | **Concluída** |
| 2 | Pré-visualização com zoom e navegação | A tela mostra o mesmo que o PDF | **Concluída** |
| 3 | HTML, TXT, imagens, faixas (grupo e total) e quebra de texto por palavra | Exemplos reproduzidos nas novas saídas | **Concluída** |
| 4 | EAN-13, EAN-8, Code 128, ITF, Code 39 e QR Code | Dígitos testados e leitura conferida em aparelho | Próxima |
| 5 | Impressora do Windows, ESC/POS, ESC/P e configuração de impressão | Cupom impresso em térmica; bytes ESC/P conferidos | Pendente |
| 6 | DANFE NFC-e a partir do XML autorizado | Conferido com XML de homologação | Pendente |
| 7 | DANFE NF-e a partir do XML autorizado | Idem, no leiaute vigente na data | Pendente |
| 8 | Ícones, logotipo da empresa e exemplos mestre-detalhe | Itens da [lista da etapa 8](#etapa-8-ícones-logotipo-e-relatórios-complexos) concluídos | Pendente (mais adiante) |

## Etapa 8: ícones, logotipo e relatórios complexos

A numeração não obriga a ordem. A base dos itens com imagens e agrupamentos ficou pronta na etapa 3 (`Rel.Imagem` e
`Remalina.Faixas`); o exemplo "Catálogo" mostra o uso, mas não substitui os itens abaixo.

Visual:

- [ ] Ícone do projeto (nos programas de exemplo e na janela de pré-visualização)
- [ ] Imagens em todos os botões da pré-visualização

Recursos de relatório:

- [ ] Logotipo da empresa no relatório
- [ ] Cabeçalho de página, rodapé de página e sumário (resumo ao final do relatório)

Exemplos, do mais simples ao mais completo:

- [ ] Mestre-detalhe: pedido com vários itens e nota com vários itens
- [ ] Pedido com cálculos (por item e totais)
- [ ] Nota com itens, impostos e totalizadores, sem valor fiscal
- [ ] Vários níveis de detalhe (pai, filho, neto, bisneto e tataraneto), com totais em cada nível, cabeçalho, rodapé e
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

- **Saídas gráficas:** estender `TPintor` (`Remalina.Desenho`) em vez de repetir as regras. A impressora do Windows
  pode partir de `Remalina.Saida.GDI`, que ainda não foi testada em impressora.
- **Códigos de barras:** a chave de acesso dos documentos fiscais pode conter letras (CNPJ alfanumérico). O Code 128
  precisa alternar entre os conjuntos A e C desde o início.
- **QR Code:** avaliar uma biblioteca de licença permissiva, como a DelphiZXingQRCode (Apache 2.0), com o crédito
  devido.
- **Fiscal:** a biblioteca apenas desenha o documento auxiliar. Não assina nem transmite. Conferir a nota técnica
  vigente antes de começar.

## Ideias de primeiras contribuições

- Salvar em HTML e TXT também pela janela de pré-visualização
- Mais exemplos (recibo, etiqueta, régua para formulários)
