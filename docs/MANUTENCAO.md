# Manutenção

## Versões

Versionamento semântico (`MAIOR.MENOR.CORREÇÃO`). Antes da 1.0, uma versão `0.x` pode mudar a API; o `CHANGELOG.md`
precisa dizer o que quebrou.

| Marco | Versão |
|---|---|
| Etapas 1 e 2 | 0.1.0 |
| Etapas 3 e 4 | 0.2.0 e 0.3.0 |
| Etapa 5 | 0.4.0 |
| Etapa 6 | 0.5.0 |
| Etapa 7 | 0.6.0 |
| API estável | 1.0.0 |

## Branches e commits

- `main` guarda só o que foi validado. O trabalho acontece em branches com nome descritivo.
- Um assunto por branch. Mensagens em português, dizendo o quê e por quê.
- Cada mudança de comportamento leva teste, documentação e linha no `CHANGELOG.md`.

## Publicar uma versão

1. Cumprir o item 10 de [VALIDACAO.md](VALIDACAO.md).
2. Mover o trecho "Não publicado" do `CHANGELOG.md` para a nova versão, com a data.
3. Integrar na `main`, criar a etiqueta `vX.Y.Z` e a *release* no GitHub.

## Integração contínua

Não há GitHub Actions por enquanto: os executores hospedados pelo GitHub não têm o Delphi licenciado. Um executor
próprio em repositório público permitiria que código de terceiros rodasse na máquina, então não é usado. A conferência
é feita com o `compilar.cmd` antes de integrar qualquer mudança, inclusive as de terceiros, **depois de lê-las**.

## Compatibilidade

- Mínimo: Delphi 10.2 Tokyo. Win32 e Win64.
- Não usar recursos de linguagem mais novos que o mínimo.
- Units do núcleo não dependem de VCL nem de FMX. Só `Remalina.Preview` usa a VCL, e só `Remalina.Saida.GDI`,
  `Remalina.Impressao.Windows` e ela usam a API do Windows.
- As páginas de código das impressoras (850, 858, 860 e 1252) vêm da conversão da RTL, que no Windows usa as tabelas
  do sistema.
- O XML dos documentos fiscais é lido com o OmniXML, que vem na RTL (`Xml.omnixmldom`), sem MSXML nem outra API do
  Windows.

## Dependências

- A biblioteca não tem dependências externas.
- Os testes usam o DUnitX.
- Ao acrescentar código de terceiros: conferir a licença, registrar origem e versão e manter o aviso de direitos.

## Problemas relatados

1. Reproduzir com um exemplo pequeno e dados fictícios.
2. Escrever o teste que falha.
3. Corrigir, atualizar o `CHANGELOG.md` e responder com a versão que traz a correção.

## Mudanças fiscais

Para o DANFE, acompanhar no Portal Nacional da NF-e as abas "Manuais", "Notas Técnicas", "Informes Técnicos" e
"Diversos" e registrar no código e no `CHANGELOG.md` a versão atendida. Antes de mudar o leiaute, ler o documento: não
preencher de memória.

| O que acompanhar | Onde muda no código |
|---|---|
| Manual do DANFE NFC-e e QR Code e notas técnicas da NFC-e | `Remalina.DANFE.NFCe` (cabeçalho da unit) e, se o XML mudar, `Remalina.NFCe` |
| Tabela de meios de pagamento (aba "Diversos") | `MeiosDePagamento` em `Remalina.DANFE.NFCe` |
| Campos da reforma tributária no DANFE NFC-e (a NT 2025.002 anuncia para uma versão futura) | `Totais` e `Itens` em `Remalina.DANFE.NFCe` |
| NT 2026.010, Anexo II do MOC e notas do DANFE da NF-e | `Remalina.DANFE.NFe` (cabeçalho da unit) e, se o XML mudar, `Remalina.NFe` |
| Campo do regime de apuração do IBS e da CBS e QR Code da NF-e (anunciados pela NT 2026.010) | `Cabecalho` e `DadosAdicionais` em `Remalina.DANFE.NFe` |

Documentos baixados do Portal não entram no repositório.
