/// DANFE NFC-e a partir de um XML. O XML de exemplo é inventado: CNPJ, CPF, chave de acesso
/// e protocolo zerados, endereço fictício, domínio reservado ".invalid" no QR Code e sem
/// assinatura. É de homologação e não tem valor fiscal.
unit Exemplos.NFCe;

interface

uses
  Remalina.Relatorio;

/// Uma NFC-e fictícia: autorizada, ou emitida em contingência offline.
function XMLDaNFCeDeExemplo(AContingencia: Boolean): string;
/// O DANFE do XML de exemplo.
procedure MontarDanfeDeExemplo(ARel: TRemalina; AContingencia: Boolean);
/// Gera, a partir de um arquivo XML, o DANFE em PDF, HTML e nos comandos ESC/POS. Nada é
/// impresso.
procedure GerarDanfe(const AArquivoXML, APasta: string);

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils,
  Remalina.NFCe, Remalina.DANFE.NFCe, Remalina.Saida.ESCPOS;

const
  /// Item: número, código, descrição, quantidade, unidade, preço, total e tributos.
  Item =
    '<det nItem="%s"><prod><cProd>%s</cProd><cEAN>SEM GTIN</cEAN><xProd>%s</xProd>' +
    '<NCM>00000000</NCM><CFOP>5102</CFOP><uCom>%4:s</uCom><qCom>%3:s</qCom>' +
    '<vUnCom>%5:s</vUnCom><vProd>%6:s</vProd><cEANTrib>SEM GTIN</cEANTrib>' +
    '<uTrib>%4:s</uTrib><qTrib>%3:s</qTrib><vUnTrib>%5:s</vUnTrib><indTot>1</indTot></prod>' +
    '<imposto><vTotTrib>%7:s</vTotTrib>' +
    '<ICMS><ICMSSN102><orig>0</orig><CSOSN>102</CSOSN></ICMSSN102></ICMS>' +
    '<PIS><PISNT><CST>07</CST></PISNT></PIS><COFINS><COFINSNT><CST>07</CST></COFINSNT></COFINS>' +
    '</imposto></det>';

  Endereco = '<xLgr>Logradouro de Exemplo</xLgr><nro>s/n</nro>' +
    '<xBairro>Bairro de Exemplo</xBairro><cMun>0000000</cMun>' +
    '<xMun>Município de Exemplo</xMun><UF>XX</UF><CEP>00000000</CEP>';

function XMLDaNFCeDeExemplo(AContingencia: Boolean): string;
var
  XML: TStringBuilder;
  Chave, Emissao, Numero, QRCode, Frete, ValorDaNota: string;
begin
  if AContingencia then
  begin
    Emissao := '9';
    Numero := '2';
    Frete := '5.00';
    ValorDaNota := '50.00';
  end
  else
  begin
    Emissao := '1';
    Numero := '1';
    Frete := '0.00';
    ValorDaNota := '45.00';
  end;
  // Estado, data, CNPJ, código numérico e dígito verificador zerados.
  Chave := StringOfChar('0', 20) + '65' + '001' + '00000000' + Numero + Emissao +
    StringOfChar('0', 9);
  // QR Code versão 3. Em contingência ele leva uma assinatura; aqui, um texto sem valor.
  QRCode := 'https://exemplo.invalid/nfce/qrcode?p=' + Chave + '|3|2';
  if AContingencia then
    QRCode := QRCode + '|30|' + ValorDaNota + '|2|00000000000|' + StringOfChar('A', 342) + '==';

  XML := TStringBuilder.Create;
  try
    XML.Append('<?xml version="1.0" encoding="UTF-8"?>');
    if not AContingencia then
      XML.Append('<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="4.00">');
    XML.Append('<NFe xmlns="http://www.portalfiscal.inf.br/nfe">')
      .Append('<infNFe versao="4.00" Id="NFe').Append(Chave).Append('">')
      .Append('<ide><cUF>00</cUF><cNF>00000000</cNF><natOp>VENDA</natOp><mod>65</mod>')
      .Append('<serie>1</serie><nNF>').Append(Numero).Append('</nNF>')
      .Append('<dhEmi>2026-11-30T10:00:00-03:00</dhEmi><tpNF>1</tpNF><idDest>1</idDest>')
      .Append('<cMunFG>0000000</cMunFG><tpImp>4</tpImp><tpEmis>').Append(Emissao)
      .Append('</tpEmis><cDV>0</cDV><tpAmb>2</tpAmb><finNFe>1</finNFe><indFinal>1</indFinal>');
    if AContingencia then
      XML.Append('<indPres>4</indPres>')
    else
      XML.Append('<indPres>1</indPres>');
    XML.Append('<procEmi>0</procEmi><verProc>Remalina</verProc>');
    if AContingencia then
      XML.Append('<dhCont>2026-11-30T09:50:00-03:00</dhCont>')
        .Append('<xJust>Contingência simulada para o exemplo</xJust>');
    XML.Append('</ide>')
      .Append('<emit><CNPJ>00000000000000</CNPJ><xNome>EMPRESA DEMO</xNome><enderEmit>')
      .Append(Endereco).Append('</enderEmit><IE>000000000</IE><CRT>1</CRT></emit>');
    if AContingencia then
      XML.Append('<dest><CPF>00000000000</CPF><xNome>Cliente Exemplo</xNome><enderDest>')
        .Append(Endereco).Append('</enderDest><indIEDest>9</indIEDest></dest>');

    XML.AppendFormat(Item, ['1', '000001', 'Pão de queijo', '2.0000', 'UN', '5.0000000000',
      '10.00', '1.30']);
    XML.AppendFormat(Item, ['2', '000002',
      'Café torrado e moído, pacote de 500 g, com uma descrição longa de exemplo', '1.0000',
      'PCT', '25.9000000000', '25.90', '3.40']);
    XML.AppendFormat(Item, ['3', '000003', 'Maçã orgânica', '1.2500', 'KG', '8.0000000000',
      '10.00', '1.30']);

    XML.Append('<total><ICMSTot><vBC>0.00</vBC><vICMS>0.00</vICMS>')
      .Append('<vICMSDeson>0.00</vICMSDeson><vFCP>0.00</vFCP><vBCST>0.00</vBCST>')
      .Append('<vST>0.00</vST><vFCPST>0.00</vFCPST><vFCPSTRet>0.00</vFCPSTRet>')
      .Append('<vProd>45.90</vProd><vFrete>').Append(Frete).Append('</vFrete>')
      .Append('<vSeg>0.00</vSeg><vDesc>0.90</vDesc><vII>0.00</vII><vIPI>0.00</vIPI>')
      .Append('<vIPIDevol>0.00</vIPIDevol><vPIS>0.00</vPIS><vCOFINS>0.00</vCOFINS>')
      .Append('<vOutro>0.00</vOutro><vNF>').Append(ValorDaNota)
      .Append('</vNF><vTotTrib>6.00</vTotTrib></ICMSTot></total>')
      .Append('<transp><modFrete>9</modFrete></transp>');
    if AContingencia then
      XML.Append('<pag><detPag><tPag>04</tPag><vPag>30.00</vPag></detPag>')
        .Append('<detPag><tPag>20</tPag><vPag>20.00</vPag></detPag></pag>')
    else
      XML.Append('<pag><detPag><tPag>01</tPag><vPag>50.00</vPag></detPag>')
        .Append('<vTroco>5.00</vTroco></pag>');
    XML.Append('<infAdic><infCpl>Exemplo do Remalina com dados fictícios. Obrigado pela ')
      .Append('preferência.</infCpl></infAdic></infNFe>')
      .Append('<infNFeSupl><qrCode><![CDATA[').Append(QRCode).Append(']]></qrCode>')
      .Append('<urlChave>https://exemplo.invalid/nfce/consulta</urlChave></infNFeSupl></NFe>');
    if not AContingencia then
      XML.Append('<protNFe versao="4.00"><infProt><tpAmb>2</tpAmb><verAplic>EXEMPLO</verAplic>')
        .Append('<chNFe>').Append(Chave).Append('</chNFe>')
        .Append('<dhRecbto>2026-11-30T10:00:03-03:00</dhRecbto>')
        .Append('<nProt>000000000000000</nProt><cStat>100</cStat>')
        .Append('<xMotivo>Autorizado o uso da NF-e</xMotivo></infProt></protNFe></nfeProc>');
    Result := XML.ToString;
  finally
    XML.Free;
  end;
end;

procedure MontarDanfeDeExemplo(ARel: TRemalina; AContingencia: Boolean);
var
  Danfe: TDanfeNFCe;
begin
  Danfe := TDanfeNFCe.Create;
  try
    Danfe.Montar(LerNFCe(XMLDaNFCeDeExemplo(AContingencia)), ARel);
  finally
    Danfe.Free;
  end;
end;

procedure GerarDanfe(const AArquivoXML, APasta: string);
var
  Danfe: TDanfeNFCe;
  Rel: TRemalina;
  Gerador: TGeradorESCPOS;
  Base, Aviso: string;
begin
  Rel := nil;
  Gerador := nil;
  Danfe := TDanfeNFCe.Create;
  try
    Rel := TRemalina.Create;
    Gerador := TGeradorESCPOS.Create;
    Danfe.Montar(LerNFCeDeArquivo(AArquivoXML), Rel);
    // O nome não repete o do XML, que costuma ser a chave de acesso.
    ForceDirectories(APasta);
    Base := TPath.Combine(APasta, 'danfe');
    Rel.ExportarPDF(Base + '.pdf');
    Rel.ExportarHTML(Base + '.html');
    Gerador.SalvarEmArquivo(Rel.Documento, Base + '.escpos.bin');
    for Aviso in Rel.Avisos do
      Writeln('  Aviso: ', Aviso);
    for Aviso in Gerador.Avisos do
      Writeln('  Aviso (ESC/POS): ', Aviso);
  finally
    Gerador.Free;
    Rel.Free;
    Danfe.Free;
  end;
end;

end.
