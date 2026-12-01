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
- Imagens PNG e JPEG (`Rel.Imagem`, unit `Remalina.Imagem`) no PDF, no HTML e na pré-visualização, com transparência e
  uma cópia só por imagem.
- Texto com quebra por palavra (`Rel.Paragrafo`, `Rel.QuebrarParagrafo`, unit `Remalina.Texto`).
- Faixas (`Remalina.Faixas`): quebra de página automática, grupos em vários níveis com cabeçalho repetido, totais por
  nível, cabeçalho e rodapé de página e sumário.
- Saída em HTML (`ExportarHTML`, `SalvarHTML`): um arquivo, com páginas em SVG nas posições do PDF.
- Saída em TXT (`ExportarTXT`, `SalvarTXT`), com molduras em caracteres e opções de codificação.
- Exemplo "Catálogo" com faixas, imagem e parágrafos. Todos os exemplos passam a ser gerados em PDF, HTML e TXT.
- Ícone do projeto (ecursos\remalina.ico, gerado por ecursos\gerar-icone.ps1) nos programas de exemplo e na pré-visualização, e ícones desenhados por código nos botões da pré-visualização (Remalina.Preview.Imagens).
- Exemplos mestre-detalhe (`exemplos/Exemplos.MestreDetalhe.pas`, com `Remalina.Faixas`): pedidos com vários itens,
  pedido com cálculos por item, notas com itens e impostos (sem valor fiscal) e cinco níveis de detalhe com total em cada um.
- DANFE da NF-e em A4 paisagem (`TDanfeNFe.Paisagem`): os mesmos quadros do retrato, em 223 colunas por 93 linhas.
  Quando não cabem na primeira folha, os dados adicionais e os itens seguem para a folha seguinte. O retrato não muda.
- DANFE Simplificado Tipo 2 em A4 retrato (`Remalina.DANFE.Simplificado`, NT 2026.003 v1.00): divisões I a IX, QR Code à esquerda das divisões VI e VII, pagamentos e troco. A leitura da NF-e passa a trazer as formas de pagamento, o troco e a URL de consulta pela chave.
- Códigos de barras EAN-13, EAN-8, Code 128 (conjuntos A, B e C), ITF e Code 39 (`Rel.CodigoDeBarras`, unit
  `Remalina.Codigos`), com o dígito verificador do EAN e a função `DigitoVerificadorGS1`.
- QR Code de gerador próprio (`Rel.QRCode`, unit `Remalina.QRCode`), versões 1 a 40 e quatro níveis de correção.
- Códigos no PDF, no HTML e na pré-visualização; no TXT, o texto legível. Aviso quando o módulo fica pequeno demais.
- Método `TPintor.Blocos`, que as saídas podem sobrescrever para pintar muitos retângulos de uma vez.
- Exemplo "Códigos de barras e QR Code".
- Impressão pelo driver do Windows (`Imprimir`, unit `Remalina.Impressao.Windows`), com cópias, intervalo de páginas,
  redução quando o relatório não cabe na área imprimível, lista de impressoras e envio de bytes à fila.
- Comandos ESC/POS para térmicas (`TGeradorESCPOS`): fontes A e B, estilos, molduras, códigos de barras e QR Code pela
  impressora ou como imagem, espaçamento e corte.
- Comandos ESC/P para matriciais (`TGeradorESCP`): densidades, estilos, molduras, altura da folha e posicionamento por
  comando ou por espaços.
- Configuração de impressão (`TConfiguracaoDeImpressao`, unit `Remalina.Impressao`), gravável em arquivo INI.
- Exemplo "Teste da impressora térmica" e programa `ImpressaoRemalina`, que lista impressoras, grava os comandos em
  arquivo ou imprime um exemplo.
- DANFE NFC-e em bobina, de 32 a 64 colunas, a partir do XML autorizado ou em contingência offline (`TDanfeNFCe`, unit
  `Remalina.DANFE.NFCe`), ainda sem conferência com XML de homologação. Leiaute atendido, conforme os documentos
  vigentes em 30/11/2026:
  - Manual de Padrões do DANFE NFC-e e QR Code, versão 6.0 (março de 2025), com o QR Code centralizado (versões 2.00 e
    3.00, como vierem no XML);
  - Contingência off-line para NFC-e, versão 2.0;
  - NT 2025.001, versão 1.03 (QR Code versão 3);
  - NT 2026.004, versão 1.01 (CNPJ alfanumérico);
  - tabela de meios de pagamento publicada em 06/03/2026 (IT 2024.002, versão 1.11);
  - a NT 2025.002, versão 1.53, ainda não altera o DANFE; a NT 2026.010 trata só da NF-e.
- Leitura do XML da NFC-e 4.00 (`LerNFCe`, unit `Remalina.NFCe`) e apoio aos documentos fiscais (`Remalina.DFe`), com
  o OmniXML da RTL.
- Exemplos "DANFE NFC-e" e "DANFE NFC-e em contingência", com XML fictício; `ExemplosRemalina danfe` gera o DANFE de
  um XML e `ImpressaoRemalina imprimir-danfe` o imprime.
- DANFE da NF-e em A4 retrato, com várias folhas (`TDanfeNFe`, unit `Remalina.DANFE.NFe`), ainda sem conferência
  com XML de homologação. Leiaute atendido, conforme os documentos vigentes em 30/11/2026:
  - NT 2026.010, versão 1.00 (DANFE da reforma tributária, produção em 01/12/2026), modelo vertical;
  - MOC 7.0, Anexo II (DANFE e código de barras), nas regras que a NT não muda;
  - MOC 7.0, Anexo III (contingência) e Visão Geral (dígito verificador);
  - NT 2026.004, versão 1.01, e NT Conjunta 2025.001 (CNPJ alfanumérico).
- Contingências FS e FS-DA (com o código de barras "Dados da NF-e"), EPEC e SVC.
- Leitura do XML da NF-e 4.00 (`LerNFe`, unit `Remalina.NFe`).
- Altura da letra por texto (`es5pt`, `es6pt`, `es7pt`, `es8pt`, `es10pt`, `es12pt`) e entrelinha `lpp12`, nas
  saídas gráficas. Sem elas, nada muda.
- `DigitoVerificadorDFe` e a leitura do protocolo e da chave de acesso em `Remalina.DFe`.
- Exemplos "DANFE NF-e" e "DANFE NF-e em contingência"; os comandos `danfe` e `imprimir-danfe` aceitam o XML da
  NF-e.

### Mudou

- Quem estendeu `TPintor` precisa implementar o novo método `Imagem`.
- A gravação em arquivo das saídas passou para `Remalina.Saida.Arquivo`.
- As molduras em caracteres passaram do TXT para `Remalina.Saida.Grade`: quem lista as units no projeto precisa
  incluí-la.
- Em `Remalina.Saida.GDI`, o desenho de imagens passou a usar pixels como unidade, e há uma nova rotina,
  `DesenharPaginaNaImpressora`.
- `TTipoDeIdentificacao` passou para `Remalina.DFe`; `Remalina.NFCe` continua oferecendo o tipo e os valores.
- ESC/P e ESC/POS geram erro em relatórios de 12 linhas por polegada.
