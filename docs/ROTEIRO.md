# Roteiro

| Etapa | Entrega | Pronta quando | Situação |
|---|---|---|---|
| 1 | Documento, texto, estilos, alinhamento, linhas, caixas, PDF | Testes passam e os exemplos geram PDF correto | **Concluída** |
| 2 | Pré-visualização com zoom e navegação | A tela mostra o mesmo que o PDF | **Concluída** |
| 3 | HTML, TXT, imagens, faixas (grupo e total) e quebra de texto por palavra | Exemplos reproduzidos nas novas saídas | Próxima |
| 4 | EAN-13, EAN-8, Code 128, ITF, Code 39 e QR Code | Dígitos testados e leitura conferida em aparelho | Pendente |
| 5 | Impressora do Windows, ESC/POS, ESC/P e configuração de impressão | Cupom impresso em térmica; bytes ESC/P conferidos | Pendente |
| 6 | DANFE NFC-e a partir do XML autorizado | Conferido com XML de homologação | Pendente |
| 7 | DANFE NF-e a partir do XML autorizado | Idem, no leiaute vigente na data | Pendente |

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

- Método de parágrafo com quebra por palavra
- Exportação para TXT
- Mais exemplos (recibo, etiqueta, régua para formulários)
