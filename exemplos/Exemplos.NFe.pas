/// DANFE da NF-e a partir de um XML. O XML de exemplo é inventado: CNPJ, chave de acesso e
/// protocolo zerados, endereço fictício, sem telefone e sem assinatura. É de homologação e não
/// tem valor fiscal.
unit Exemplos.NFe;

interface

uses
  Remalina.Relatorio;

/// Uma NF-e fictícia: autorizada, com três itens, ou emitida em contingência com formulário
/// de segurança (FS-DA), ainda sem protocolo, com itens para mais de uma folha.
function XMLDaNFeDeExemplo(AContingencia: Boolean): string;
/// O DANFE do XML de exemplo.
procedure MontarDanfeNFeDeExemplo(ARel: TRemalina; AContingencia: Boolean);
/// O mesmo DANFE, em A4 paisagem.
procedure MontarDanfeNFePaisagemDeExemplo(ARel: TRemalina);
/// O DANFE Simplificado Tipo 2 do XML de exemplo (com QR Code e URL de consulta fictícios).
procedure MontarDanfeSimplificadoDeExemplo(ARel: TRemalina);
/// O mesmo DANFE Simplificado em bobina de 80 mm.
procedure MontarDanfeSimplificadoCupomDeExemplo(ARel: TRemalina);
/// Verdadeiro quando o arquivo é de uma NF-e (modelo 55), e não de outro documento.
function ArquivoDeNFe(const AArquivoXML: string): Boolean;
/// Gera, a partir de um arquivo XML, o DANFE da NF-e em PDF e HTML. Nada é impresso.
procedure GerarDanfeNFe(const AArquivoXML, APasta: string);

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils,
  Remalina.DFe, Remalina.NFe, Remalina.DANFE.NFe, Remalina.DANFE.Simplificado;

const
  ItensNaContingencia = 24;

  Endereco = '<xLgr>Logradouro de Exemplo</xLgr><nro>100</nro>' +
    '<xBairro>Bairro de Exemplo</xBairro><cMun>0000000</cMun>' +
    '<xMun>Município de Exemplo</xMun><UF>XX</UF><CEP>00000000</CEP>';

type
  /// Os valores de um item, em reais.
  TValores = record
    Produto: Currency;
    ICMS: Currency;
    BaseDoIPI: Currency;
    IPI: Currency;
    IBSUF: Currency;
    CBS: Currency;
    BaseDoIS: Currency;
    Seletivo: Currency;
    procedure Somar(const AOutro: TValores);
  end;

procedure TValores.Somar(const AOutro: TValores);
begin
  Produto := Produto + AOutro.Produto;
  ICMS := ICMS + AOutro.ICMS;
  BaseDoIPI := BaseDoIPI + AOutro.BaseDoIPI;
  IPI := IPI + AOutro.IPI;
  IBSUF := IBSUF + AOutro.IBSUF;
  CBS := CBS + AOutro.CBS;
  BaseDoIS := BaseDoIS + AOutro.BaseDoIS;
  Seletivo := Seletivo + AOutro.Seletivo;
end;

function Numero(const AValor: Currency; const AMascara: string = '0.00'): string;
var
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Create;
  Formato.DecimalSeparator := '.';
  Result := FormatCurr(AMascara, AValor, Formato);
end;

// Três tipos de item que se repetem: com IPI, com alíquota reduzida e unidade tributável
// diferente, e sujeito ao Imposto Seletivo.
procedure Item(AXML: TStringBuilder; ANumero: Integer; var ATotais: TValores);
const
  Descricoes: array[0..2] of string = ('Caixa organizadora de exemplo',
    'Parafuso de exemplo, caixa com cem unidades, com uma descrição longa de demonstração',
    'Bebida de exemplo sujeita ao imposto seletivo');
  Quantidades: array[0..2] of Currency = (10, 2, 5);
  Precos: array[0..2] of Currency = (25, 40, 20);
  Unidades: array[0..2] of string = ('UN', 'CX', 'UN');
var
  Tipo: Integer;
  Valores: TValores;
  AliquotaCheia: Boolean;
  Situacao: string;
begin
  Tipo := (ANumero - 1) mod 3;
  Valores := Default(TValores);
  Valores.Produto := Quantidades[Tipo] * Precos[Tipo];
  Valores.ICMS := Valores.Produto * 18 / 100;
  if Tipo = 0 then
  begin
    Valores.BaseDoIPI := Valores.Produto;
    Valores.IPI := Valores.Produto * 5 / 100;
  end;
  AliquotaCheia := Tipo <> 1;
  if AliquotaCheia then
  begin
    Valores.IBSUF := Valores.Produto / 1000;
    Valores.CBS := Valores.Produto * 9 / 1000;
  end
  else
  begin
    // Redução de 60%: alíquotas efetivas de 0,04% e 0,36%.
    Valores.IBSUF := Valores.Produto * 4 / 10000;
    Valores.CBS := Valores.Produto * 36 / 10000;
  end;
  // As contas do exemplo são arredondadas para centavos.
  Valores.IBSUF := Round(Valores.IBSUF * 100) / 100;
  Valores.CBS := Round(Valores.CBS * 100) / 100;
  if Tipo = 2 then
  begin
    Valores.BaseDoIS := Valores.Produto;
    Valores.Seletivo := Valores.Produto / 100;
  end;
  ATotais.Somar(Valores);

  AXML.AppendFormat('<det nItem="%d"><prod><cProd>%.6d</cProd><cEAN>SEM GTIN</cEAN>' +
    '<xProd>%s</xProd><NCM>00000000</NCM><CFOP>5102</CFOP><uCom>%s</uCom>' +
    '<qCom>%s</qCom><vUnCom>%s</vUnCom><vProd>%s</vProd><cEANTrib>SEM GTIN</cEANTrib>',
    [ANumero, ANumero, Descricoes[Tipo], Unidades[Tipo], Numero(Quantidades[Tipo], '0.0000'),
    Numero(Precos[Tipo], '0.0000'), Numero(Valores.Produto)]);
  if Tipo = 1 then
    AXML.Append('<uTrib>UN</uTrib><qTrib>200.0000</qTrib><vUnTrib>0.4000</vUnTrib>')
  else
    AXML.AppendFormat('<uTrib>%s</uTrib><qTrib>%s</qTrib><vUnTrib>%s</vUnTrib>',
      [Unidades[Tipo], Numero(Quantidades[Tipo], '0.0000'), Numero(Precos[Tipo], '0.0000')]);
  AXML.Append('<indTot>1</indTot></prod><imposto>')
    .AppendFormat('<ICMS><ICMS00><orig>0</orig><CST>00</CST><modBC>3</modBC><vBC>%s</vBC>' +
      '<pICMS>18.00</pICMS><vICMS>%s</vICMS></ICMS00></ICMS>',
      [Numero(Valores.Produto), Numero(Valores.ICMS)]);
  if Tipo = 0 then
    AXML.AppendFormat('<IPI><cEnq>999</cEnq><IPITrib><CST>50</CST><vBC>%s</vBC>' +
      '<pIPI>5.00</pIPI><vIPI>%s</vIPI></IPITrib></IPI>',
      [Numero(Valores.BaseDoIPI), Numero(Valores.IPI)]);
  AXML.Append('<PIS><PISNT><CST>07</CST></PISNT></PIS>')
    .Append('<COFINS><COFINSNT><CST>07</CST></COFINSNT></COFINS>');
  if Tipo = 2 then
    AXML.AppendFormat('<IS><CSTIS>000</CSTIS><cClassTribIS>000001</cClassTribIS>' +
      '<vBCIS>%s</vBCIS><pIS>1.0000</pIS><vIS>%s</vIS></IS>',
      [Numero(Valores.BaseDoIS), Numero(Valores.Seletivo)]);

  if AliquotaCheia then
    Situacao := '000'
  else
    Situacao := '200';
  AXML.AppendFormat('<IBSCBS><CST>%s</CST><cClassTrib>%s001</cClassTrib>' +
    '<gIBSCBS><vBC>%s</vBC>', [Situacao, Situacao, Numero(Valores.Produto)]);
  AXML.Append('<gIBSUF><pIBSUF>0.1000</pIBSUF>');
  if not AliquotaCheia then
    AXML.Append('<gRed><pRedAliq>60.0000</pRedAliq><pAliqEfet>0.0400</pAliqEfet></gRed>');
  AXML.AppendFormat('<vIBSUF>%s</vIBSUF></gIBSUF><gIBSMun><pIBSMun>0.0000</pIBSMun>',
    [Numero(Valores.IBSUF)]);
  if not AliquotaCheia then
    AXML.Append('<gRed><pRedAliq>60.0000</pRedAliq><pAliqEfet>0.0000</pAliqEfet></gRed>');
  AXML.AppendFormat('<vIBSMun>0.00</vIBSMun></gIBSMun><vIBS>%s</vIBS><gCBS><pCBS>0.9000</pCBS>',
    [Numero(Valores.IBSUF)]);
  if not AliquotaCheia then
    AXML.Append('<gRed><pRedAliq>60.0000</pRedAliq><pAliqEfet>0.3600</pAliqEfet></gRed>');
  AXML.AppendFormat('<vCBS>%s</vCBS></gCBS></gIBSCBS></IBSCBS></imposto>',
    [Numero(Valores.CBS)]);
  if Tipo = 1 then
    AXML.Append('<infAdProd>Informação adicional do item de exemplo.</infAdProd>');
  AXML.Append('</det>');
end;

function XMLDaNFeDeExemplo(AContingencia: Boolean): string;
const
  Frete = 20;
var
  XML: TStringBuilder;
  Totais: TValores;
  Chave, Emissao, Numeracao: string;
  Quantidade, I: Integer;
  ValorDaNota, Parcela, Valor: Currency;
begin
  if AContingencia then
  begin
    Emissao := '5';
    Numeracao := '2';
    Quantidade := ItensNaContingencia;
  end
  else
  begin
    Emissao := '1';
    Numeracao := '1';
    Quantidade := 3;
  end;
  // Estado, data, CNPJ, código numérico e dígito verificador zerados.
  Chave := StringOfChar('0', 20) + '55' + '001' + '00000000' + Numeracao + Emissao +
    StringOfChar('0', 9);

  Totais := Default(TValores);
  XML := TStringBuilder.Create;
  try
    XML.Append('<?xml version="1.0" encoding="UTF-8"?>');
    if not AContingencia then
      XML.Append('<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="4.00">');
    XML.Append('<NFe xmlns="http://www.portalfiscal.inf.br/nfe">')
      .Append('<infNFe versao="4.00" Id="NFe').Append(Chave).Append('">')
      .Append('<ide><cUF>00</cUF><cNF>00000000</cNF><natOp>VENDA DE MERCADORIA</natOp>')
      .Append('<mod>55</mod><serie>1</serie><nNF>').Append(Numeracao).Append('</nNF>')
      .Append('<dhEmi>2026-12-01T10:00:00-03:00</dhEmi>')
      .Append('<dhSaiEnt>2026-12-01T14:30:00-03:00</dhSaiEnt><tpNF>1</tpNF>')
      .Append('<idDest>1</idDest><cMunFG>0000000</cMunFG><tpImp>1</tpImp><tpEmis>')
      .Append(Emissao).Append('</tpEmis><cDV>0</cDV><tpAmb>2</tpAmb><finNFe>1</finNFe>')
      .Append('<indFinal>0</indFinal><indPres>9</indPres><procEmi>0</procEmi>')
      .Append('<verProc>Remalina</verProc>');
    if AContingencia then
      XML.Append('<dhCont>2026-12-01T09:50:00-03:00</dhCont>')
        .Append('<xJust>Contingência simulada para o exemplo</xJust>');
    XML.Append('</ide>')
      .Append('<emit><CNPJ>00000000000000</CNPJ><xNome>EMPRESA DEMO</xNome><enderEmit>')
      .Append(Endereco).Append('</enderEmit><IE>000000000</IE><CRT>3</CRT></emit>')
      .Append('<dest><CNPJ>00000000000000</CNPJ><xNome>Cliente Exemplo</xNome><enderDest>')
      .Append(Endereco).Append('</enderDest><indIEDest>1</indIEDest><IE>000000000</IE></dest>');

    for I := 1 to Quantidade do
      Item(XML, I, Totais);
    ValorDaNota := Totais.Produto + Totais.IPI + Frete;

    XML.AppendFormat('<total><ICMSTot><vBC>%s</vBC><vICMS>%s</vICMS>' +
      '<vICMSDeson>0.00</vICMSDeson><vFCP>0.00</vFCP><vBCST>0.00</vBCST><vST>0.00</vST>' +
      '<vFCPST>0.00</vFCPST><vFCPSTRet>0.00</vFCPSTRet><vProd>%s</vProd>' +
      '<vFrete>%s</vFrete><vSeg>0.00</vSeg><vDesc>0.00</vDesc><vII>0.00</vII>' +
      '<vIPI>%s</vIPI><vIPIDevol>0.00</vIPIDevol><vPIS>0.00</vPIS><vCOFINS>0.00</vCOFINS>' +
      '<vOutro>0.00</vOutro><vNF>%s</vNF></ICMSTot>',
      [Numero(Totais.Produto), Numero(Totais.ICMS), Numero(Totais.Produto), Numero(Frete),
      Numero(Totais.IPI), Numero(ValorDaNota)]);
    XML.AppendFormat('<ISTot><vIS>%s</vIS></ISTot>', [Numero(Totais.Seletivo)]);
    XML.AppendFormat('<IBSCBSTot><vBCIBSCBS>%s</vBCIBSCBS><gIBS><gIBSUF><vDif>0.00</vDif>' +
      '<vDevTrib>0.00</vDevTrib><vIBSUF>%s</vIBSUF></gIBSUF><gIBSMun><vDif>0.00</vDif>' +
      '<vDevTrib>0.00</vDevTrib><vIBSMun>0.00</vIBSMun></gIBSMun><vIBS>%s</vIBS>' +
      '<vCredPres>0.00</vCredPres><vCredPresCondSus>0.00</vCredPresCondSus></gIBS><gCBS>' +
      '<vDif>0.00</vDif><vDevTrib>0.00</vDevTrib><vCBS>%s</vCBS><vCredPres>0.00</vCredPres>' +
      '<vCredPresCondSus>0.00</vCredPresCondSus></gCBS></IBSCBSTot></total>',
      [Numero(Totais.Produto), Numero(Totais.IBSUF), Numero(Totais.IBSUF), Numero(Totais.CBS)]);

    XML.Append('<transp><modFrete>0</modFrete><transporta><CNPJ>00000000000000</CNPJ>')
      .Append('<xNome>Transportadora Exemplo</xNome><IE>000000000</IE>')
      .Append('<xEnder>Rodovia de Exemplo, km 10</xEnder><xMun>Município de Exemplo</xMun>')
      .Append('<UF>XX</UF></transporta><veicTransp><placa>AAA0A00</placa><UF>XX</UF>')
      .Append('</veicTransp><vol><qVol>2</qVol><esp>CAIXA</esp><marca>EXEMPLO</marca>')
      .Append('<nVol>001</nVol><pesoL>12.500</pesoL><pesoB>13.200</pesoB></vol></transp>');
    XML.AppendFormat('<cobr><fat><nFat>000001</nFat><vOrig>%s</vOrig><vDesc>0.00</vDesc>' +
      '<vLiq>%s</vLiq></fat>', [Numero(ValorDaNota), Numero(ValorDaNota)]);
    // Três parcelas; a última fica com os centavos que sobrarem.
    Parcela := Trunc(ValorDaNota / 3);
    for I := 1 to 3 do
    begin
      Valor := Parcela;
      if I = 3 then
        Valor := ValorDaNota - 2 * Parcela;
      XML.AppendFormat('<dup><nDup>%.3d</nDup><dVenc>2027-0%d-10</dVenc>' +
        '<vDup>%s</vDup></dup>', [I, I, Numero(Valor)]);
    end;
    XML.Append('</cobr><pag><detPag><tPag>15</tPag><vPag>').Append(Numero(ValorDaNota))
      .Append('</vPag></detPag></pag>')
      .Append('<infAdic><infCpl>Exemplo do Remalina com dados fictícios.');
    if AContingencia then
      for I := 1 to 14 do
        XML.AppendFormat(' Observação de exemplo número %d, para o texto continuar na folha ' +
          'seguinte do documento auxiliar.', [I]);
    XML.Append('</infCpl></infAdic></infNFe></NFe>');
    if not AContingencia then
      XML.Append('<protNFe versao="4.00"><infProt><tpAmb>2</tpAmb><verAplic>EXEMPLO</verAplic>')
        .Append('<chNFe>').Append(Chave).Append('</chNFe>')
        .Append('<dhRecbto>2026-12-01T10:00:03-03:00</dhRecbto>')
        .Append('<nProt>000000000000000</nProt><cStat>100</cStat>')
        .Append('<xMotivo>Autorizado o uso da NF-e</xMotivo></infProt></protNFe></nfeProc>');
    Result := XML.ToString;
  finally
    XML.Free;
  end;
end;

procedure MontarDanfeNFeDeExemplo(ARel: TRemalina; AContingencia: Boolean);
var
  Danfe: TDanfeNFe;
begin
  Danfe := TDanfeNFe.Create;
  try
    Danfe.Montar(LerNFe(XMLDaNFeDeExemplo(AContingencia)), ARel);
  finally
    Danfe.Free;
  end;
end;

procedure MontarDanfeNFePaisagemDeExemplo(ARel: TRemalina);
var
  Danfe: TDanfeNFe;
begin
  Danfe := TDanfeNFe.Create;
  try
    Danfe.Paisagem := True;
    Danfe.Montar(LerNFe(XMLDaNFeDeExemplo(False)), ARel);
  finally
    Danfe.Free;
  end;
end;

procedure MontarSimplificado(ARel: TRemalina; ACupom: Boolean);
const
  // Fictícios: a URL e o QR Code não são assinados nem consultáveis.
  Suplementar = '<infNFeSupl>' +
    '<qrCode>http://www.sefazexemplo.gov.br/nfe/qrcode?p=00000000000000000000000000000000000000000000|3|2</qrCode>' +
    '<urlChave>http://www.sefazexemplo.gov.br/nfe/consulta</urlChave></infNFeSupl>';
var
  Xml: string;
  Danfe: TDanfeSimplificado;
begin
  Xml := XMLDaNFeDeExemplo(False);
  Xml := StringReplace(Xml, '</NFe>', Suplementar + '</NFe>', []);
  Danfe := TDanfeSimplificado.Create;
  try
    Danfe.Cupom := ACupom;
    Danfe.Montar(LerNFe(Xml), ARel);
  finally
    Danfe.Free;
  end;
end;

procedure MontarDanfeSimplificadoDeExemplo(ARel: TRemalina);
begin
  MontarSimplificado(ARel, False);
end;

procedure MontarDanfeSimplificadoCupomDeExemplo(ARel: TRemalina);
begin
  MontarSimplificado(ARel, True);
end;


function ArquivoDeNFe(const AArquivoXML: string): Boolean;
var
  Texto: string;
begin
  if not FileExists(AArquivoXML) then
    raise Exception.CreateFmt('XML não encontrado: "%s".', [AArquivoXML]);
  Texto := DecodificarXMLDFe(TFile.ReadAllBytes(AArquivoXML));
  // Aceita o elemento com ou sem prefixo de espaço de nomes.
  Result := (Pos('mod>55<', Texto) > 0);
end;

procedure GerarDanfeNFe(const AArquivoXML, APasta: string);
var
  Danfe: TDanfeNFe;
  Rel: TRemalina;
  Base, Aviso: string;
begin
  Rel := nil;
  Danfe := TDanfeNFe.Create;
  try
    Rel := TRemalina.Create;
    Danfe.Montar(LerNFeDeArquivo(AArquivoXML), Rel);
    // O nome não repete o do XML, que costuma ser a chave de acesso.
    ForceDirectories(APasta);
    Base := TPath.Combine(APasta, 'danfe');
    Rel.ExportarPDF(Base + '.pdf');
    Rel.ExportarHTML(Base + '.html');
    for Aviso in Rel.Avisos do
      Writeln('  Aviso: ', Aviso);
  finally
    Rel.Free;
    Danfe.Free;
  end;
end;

end.
