# Gera o icone do projeto (remalina.ico) desenhado pelo proprio projeto: um quadrado azul de
# cantos arredondados, a letra R em branco e um ponto vermelho, como o logotipo dos exemplos.
# Nao usa imagem de terceiros. Cada tamanho vai como bitmap de 32 bits (compativel com o
# brcc32 do Delphi 10.2).
# Uso, na pasta do projeto:  powershell -NoProfile -ExecutionPolicy Bypass -File recursos\gerar-icone.ps1 [-Visualizar caminho.png]
param([string]$Visualizar = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$aqui = $PSScriptRoot
$saida = Join-Path $aqui 'remalina.ico'
$tamanhos = @(16, 32, 48)

function Desenhar([int]$tamanho) {
  $bmp = New-Object System.Drawing.Bitmap($tamanho, $tamanho, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $g.Clear([System.Drawing.Color]::Transparent)

  # Quadrado com cantos arredondados (raio de 1/5 do lado).
  $r = [single]($tamanho * 0.2)
  $d = [single]$r * 2
  $x = [single]1; $y = [single]1; $w = [single]($tamanho - 2); $h = [single]($tamanho - 2)
  $caminho = New-Object System.Drawing.Drawing2D.GraphicsPath
  $caminho.AddArc($x, $y, $d, $d, 180, 90)
  $caminho.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $caminho.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $caminho.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $caminho.CloseFigure()
  $azul = [System.Drawing.Color]::FromArgb(255, 31, 78, 154)
  $g.FillPath((New-Object System.Drawing.SolidBrush($azul)), $caminho)

  # A letra R, em branco, centralizada.
  $tamanhoDaFonte = [single]($tamanho * 0.62)
  $fonte = New-Object System.Drawing.Font('Arial', $tamanhoDaFonte, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $formato = New-Object System.Drawing.StringFormat
  $formato.Alignment = [System.Drawing.StringAlignment]::Center
  $formato.LineAlignment = [System.Drawing.StringAlignment]::Center
  $branco = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
  $g.DrawString('R', $fonte, $branco, (New-Object System.Drawing.RectangleF([single]0, [single]($tamanho * 0.04), [single]$tamanho, [single]$tamanho)), $formato)

  # Ponto vermelho no canto superior direito, como no logotipo.
  $pontoD = [single]($tamanho * 0.22)
  $vermelho = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 224, 60, 49))
  $g.FillEllipse($vermelho, [single]($tamanho - $pontoD - $tamanho * 0.08), [single]($tamanho * 0.08), $pontoD, $pontoD)

  $g.Dispose()
  return $bmp
}

function PixelsDIB($bmp) {
  # Linhas de baixo para cima, em BGRA, como o formato DIB pede.
  $n = $bmp.Width
  $dados = New-Object byte[] ($n * $n * 4)
  $rect = New-Object System.Drawing.Rectangle(0, 0, $n, $n)
  $dados_bmp = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $copia = New-Object byte[] ([Math]::Abs($dados_bmp.Stride) * $n)
  [System.Runtime.InteropServices.Marshal]::Copy($dados_bmp.Scan0, $copia, 0, $copia.Length)
  $bmp.UnlockBits($dados_bmp)
  for ($linha = 0; $linha -lt $n; $linha++) {
    [Array]::Copy($copia, $linha * $dados_bmp.Stride, $dados, ($n - 1 - $linha) * $n * 4, $n * 4)
  }
  return ,$dados
}

$imagens = @()
foreach ($t in $tamanhos) {
  $bmp = Desenhar $t
  $pixels = PixelsDIB $bmp
  $linhaMascara = [int]([Math]::Ceiling($t / 32.0) * 4)
  $mascara = New-Object byte[] ($linhaMascara * $t)
  $ms = New-Object IO.MemoryStream
  $bw = New-Object IO.BinaryWriter($ms)
  $bw.Write([int32]40); $bw.Write([int32]$t); $bw.Write([int32]($t * 2)); $bw.Write([int16]1); $bw.Write([int16]32)
  $bw.Write([int32]0); $bw.Write([int32]($pixels.Length + $mascara.Length)); $bw.Write([int32]0); $bw.Write([int32]0)
  $bw.Write([int32]0); $bw.Write([int32]0)
  $bw.Write($pixels)
  $bw.Write($mascara)
  $bw.Flush()
  $imagens += ,@{ Tamanho = $t; Dados = $ms.ToArray() }
  if ($t -eq 48 -and $Visualizar -ne '') { $bmp.Save($Visualizar, [System.Drawing.Imaging.ImageFormat]::Png) }
  $bmp.Dispose()
}

$arquivo = New-Object IO.MemoryStream
$escrita = New-Object IO.BinaryWriter($arquivo)
$escrita.Write([int16]0); $escrita.Write([int16]1); $escrita.Write([int16]$imagens.Count)
$deslocamento = 6 + 16 * $imagens.Count
foreach ($imagem in $imagens) {
  $t = $imagem.Tamanho
  $tam = if ($t -ge 256) { 0 } else { $t }
  $escrita.Write([byte]$tam); $escrita.Write([byte]$tam); $escrita.Write([byte]0); $escrita.Write([byte]0)
  $escrita.Write([int16]1); $escrita.Write([int16]32)
  $escrita.Write([int32]$imagem.Dados.Length); $escrita.Write([int32]$deslocamento)
  $deslocamento += $imagem.Dados.Length
}
foreach ($imagem in $imagens) { $escrita.Write([byte[]]$imagem.Dados) }
$escrita.Flush()
[IO.File]::WriteAllBytes($saida, $arquivo.ToArray())
"Icone gravado: $saida ($($arquivo.Length) bytes, tamanhos: $($tamanhos -join ', '))"
