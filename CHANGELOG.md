# Histórico de mudanças

## Não publicado

### Acrescentado

- Modelo de documento por linha e coluna, sem dependência de VCL.
- API `TRemalina`: textos com estilos e alinhamento, valores no formato brasileiro, linhas, caixas, fundos e eventos de
  página com "Página X de Y".
- Gerador de PDF próprio, com compressão e saída determinística.
- Exemplos com dados fictícios: listagem agrupada, pedido, cupom e mostruário de estilos.
- Testes automatizados com DUnitX (Win32 e Win64) e script `compilar.cmd`.
- Pré-visualização na tela (`PreVisualizar`, unit `Remalina.Preview`, VCL): zoom (10% a 400%, tamanho real, largura e
  página inteira), navegação entre páginas, rolagem, atalhos de teclado e gravação em PDF. Não imprime.
- `Remalina.Desenho`, com as regras de desenho comuns ao PDF e à tela, e `Remalina.Saida.GDI`, que desenha uma página
  em um contexto de dispositivo do Windows.
- `TExportadorPDF.SalvarEmArquivo` e `TDocumento.ExigirPaginas`.
- Exemplo com janela (`exemplos/PreVisualizacaoRemalina.dpr`); `MontarExemplo` permite usar os relatórios fictícios sem
  gravar arquivo.
