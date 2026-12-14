# Diagnostico de rede para Windows
# Mede o sinal do Wi-Fi, a ocupacao dos canais pelos vizinhos, a velocidade do cabo,
# a latencia ate o roteador e ate a internet, e sugere o que ajustar.
# Nao altera nenhuma configuracao: so le e mede.
#
# Como rodar (PowerShell, na pasta do arquivo):
#   powershell -ExecutionPolicy Bypass -File .\diagnostico-rede.ps1

$ErrorActionPreference = 'SilentlyContinue'
$dicas = New-Object System.Collections.Generic.List[string]
$relatorio = Join-Path ([Environment]::GetFolderPath('Desktop')) 'diagnostico-rede.txt'
Start-Transcript -Path $relatorio -Force | Out-Null

function Titulo($t) { Write-Host ''; Write-Host "=== $t ===" -ForegroundColor Cyan }

function Pegar($texto, $padrao) {
    $m = [regex]::Match($texto, "(?im)^\s*(?:$padrao)\s*:\s*(.+)$")
    if ($m.Success) { $m.Groups[1].Value.Trim() } else { $null }
}

function Numero($s) {
    if ($s -and ($s -match '(\d+([.,]\d+)?)')) { [double]($Matches[1] -replace ',', '.') } else { $null }
}

function Medir($alvo, $n = 30) {
    $p = New-Object System.Net.NetworkInformation.Ping
    $tempos = @(); $perdas = 0
    for ($i = 0; $i -lt $n; $i++) {
        try {
            $r = $p.Send($alvo, 1000)
            if ($r.Status -eq 'Success') { $tempos += [int]$r.RoundtripTime } else { $perdas++ }
        } catch { $perdas++ }
        Start-Sleep -Milliseconds 200
    }
    $jitter = 0
    if ($tempos.Count -gt 1) {
        $dif = 0
        for ($i = 1; $i -lt $tempos.Count; $i++) { $dif += [math]::Abs($tempos[$i] - $tempos[$i - 1]) }
        $jitter = [math]::Round($dif / ($tempos.Count - 1), 1)
    }
    $media = if ($tempos.Count) { [math]::Round(($tempos | Measure-Object -Average).Average, 1) } else { $null }
    $max = if ($tempos.Count) { ($tempos | Measure-Object -Maximum).Maximum } else { $null }
    [pscustomobject]@{
        Alvo = $alvo; Media = $media; Maximo = $max; Jitter = $jitter
        Perda = [math]::Round(100 * $perdas / $n, 1)
    }
}

# ---------------------------------------------------------------- conexoes ativas
Titulo 'Conexoes ativas'
$ativos = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and
    $_.InterfaceDescription -notmatch 'Virtual|VPN|Hyper-V|VMware|VirtualBox|TAP|Loopback|Bluetooth' }
$ativos | ForEach-Object { Write-Host ("{0}  |  {1}  |  {2}" -f $_.Name, $_.InterfaceDescription, $_.LinkSpeed) }

$cabo = $ativos | Where-Object { $_.MediaType -eq '802.3' }
foreach ($c in $cabo) {
    $mbps = $c.ReceiveLinkSpeed / 1e6
    if ($mbps -gt 0 -and $mbps -lt 1000) {
        $dicas.Add("O cabo '$($c.Name)' esta conectado a $mbps Mbps, e nao a 1000 Mbps. Troque o cabo por um Cat5e ou Cat6 novo, confira se esta bem encaixado e teste outra porta LAN do roteador.")
    }
}

# ---------------------------------------------------------------- Wi-Fi atual
$wifiTxt = (netsh wlan show interfaces) -join "`n"
$temWifi = $wifiTxt -match 'BSSID'
$banda = $null; $sinal = $null

if ($temWifi) {
    Titulo 'Wi-Fi conectado'
    $ssid   = Pegar $wifiTxt 'SSID'
    $radio  = Pegar $wifiTxt 'Radio type|Tipo de r.dio'
    $banda  = Pegar $wifiTxt 'Band|Banda'
    $canal  = Pegar $wifiTxt 'Channel|Canal'
    $sinal  = Numero (Pegar $wifiTxt 'Signal|Sinal')
    $rx     = Numero (Pegar $wifiTxt 'Receive rate.*|Taxa de recep.*')
    $tx     = Numero (Pegar $wifiTxt 'Transmit rate.*|Taxa de transmiss.*')
    $rssi   = Pegar $wifiTxt 'Rssi'

    Write-Host "Rede: $ssid"
    Write-Host "Padrao: $radio   Banda: $banda   Canal: $canal"
    Write-Host "Sinal: $sinal %   RSSI: $rssi dBm"
    Write-Host "Velocidade da conexao: recebe $rx Mbps / envia $tx Mbps"

    $em5 = ($banda -match '^5') -or ([int]$canal -gt 14)
    if (-not $banda) { $banda = if ($em5) { '5 GHz' } else { '2,4 GHz' } }

    if ($sinal -lt 50) {
        $dicas.Add("Sinal fraco ($sinal %). O PC esta longe demais ou atras de muitas paredes. Melhor solucao: cabo ou Powerline. Sem isso: adaptador Wi-Fi 6 com antena externa, ou um segundo roteador Huawei em Mesh+ perto do PC.")
    } elseif ($sinal -lt 70) {
        $dicas.Add("Sinal medio ($sinal %). Tire a antena do PC de tras do gabinete (use um extensor USB) e eleve o roteador para um lugar alto e central.")
    }
    if (-not $em5 -and $sinal -ge 70) {
        $dicas.Add("Voce esta em 2,4 GHz com sinal bom. Conecte na rede de 5 GHz, que e bem mais rapida a essa distancia. No roteador, separe os nomes das redes 2,4 e 5 GHz para escolher.")
    }
    if ($radio -match '802\.11(n|g|b|a)$') {
        $dicas.Add("A placa Wi-Fi do PC esta usando $radio, um padrao antigo. O roteador e Wi-Fi 6 (802.11ax), mas so entrega isso com uma placa Wi-Fi 6. Considere trocar a placa ou o adaptador USB.")
    }
    if ($em5 -and $rx -and $rx -lt 300 -and $sinal -ge 70) {
        $dicas.Add("Em 5 GHz com sinal bom, a conexao deveria passar de 300 Mbps, mas esta em $rx Mbps. Confira no roteador se a largura de canal esta em 80 MHz e atualize o driver da placa Wi-Fi.")
    }
} else {
    Titulo 'Wi-Fi'
    Write-Host 'Nenhuma conexao Wi-Fi ativa (provavelmente voce esta no cabo).'
}

# ---------------------------------------------------------------- vizinhos e canais
Titulo 'Redes vizinhas por canal'
$redes = netsh wlan show networks mode=bssid
$canais = @()
foreach ($l in $redes) {
    if ($l -match '^\s*(Channel|Canal)\s*:\s*(\d+)') { $canais += [int]$Matches[2] }
}

if ($canais.Count -eq 0) {
    Write-Host 'Nao foi possivel listar as redes vizinhas.'
    Write-Host 'No Windows 11, ative: Configuracoes > Privacidade > Localizacao > "Permitir que apps da area de trabalho acessem sua localizacao" e rode de novo.'
} else {
    $canais | Group-Object | Sort-Object { [int]$_.Name } |
        ForEach-Object { Write-Host ("Canal {0,3}: {1} rede(s)" -f $_.Name, $_.Count) }

    $c24 = $canais | Where-Object { $_ -le 14 }
    if ($c24) {
        $ocupacao = foreach ($c in 1, 6, 11) {
            [pscustomobject]@{ Canal = $c; Redes = @($c24 | Where-Object { [math]::Abs($_ - $c) -lt 5 }).Count }
        }
        $melhor24 = ($ocupacao | Sort-Object Redes | Select-Object -First 1)
        Write-Host ''
        Write-Host ("2,4 GHz -> canal 1: {0} | canal 6: {1} | canal 11: {2} (redes que interferem)" -f $ocupacao[0].Redes, $ocupacao[1].Redes, $ocupacao[2].Redes)
        $dicas.Add("No roteador, fixe o canal de 2,4 GHz em $($melhor24.Canal) (o menos disputado agora) com largura de 20 MHz.")
    }

    $c5 = $canais | Where-Object { $_ -gt 14 }
    $baixo = @($c5 | Where-Object { $_ -ge 36 -and $_ -le 48 }).Count
    $alto  = @($c5 | Where-Object { $_ -ge 149 -and $_ -le 165 }).Count
    Write-Host ("5 GHz   -> canais 36-48: {0} rede(s) | canais 149-161: {1} rede(s)" -f $baixo, $alto)
    $faixa = if ($alto -lt $baixo) { '149 a 161 (use o 149)' } else { '36 a 48 (use o 36)' }
    $dicas.Add("No roteador, fixe o canal de 5 GHz na faixa $faixa com largura de 80 MHz.")
}

# ---------------------------------------------------------------- latencia
Titulo 'Latencia (30 pings cada, aguarde uns 15 segundos)'
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
$rot = if ($gw) { Medir $gw } else { $null }
$net = Medir '1.1.1.1'

foreach ($r in @($rot, $net)) {
    if ($r) {
        Write-Host ("{0,-15} media {1} ms | pico {2} ms | variacao {3} ms | perda {4} %" -f $r.Alvo, $r.Media, $r.Maximo, $r.Jitter, $r.Perda)
    }
}

if ($rot) {
    if ($rot.Perda -gt 0 -or $rot.Media -gt 10 -or $rot.Jitter -gt 5) {
        $dicas.Add("A conexao entre o PC e o ROTEADOR esta instavel (media $($rot.Media) ms, perda $($rot.Perda) %). O problema esta no Wi-Fi da casa: aplique as dicas de canal, posicao e placa acima.")
    } elseif ($net.Perda -gt 1 -or $net.Media -gt 60 -or $net.Jitter -gt 15) {
        $dicas.Add("Ate o roteador esta tudo bem, mas ate a internet ha lentidao ou perda (media $($net.Media) ms, perda $($net.Perda) %). O problema esta na OPERADORA ou no modem dela: reinicie o modem e, se continuar, abra chamado com este relatorio.")
    }
}

# ---------------------------------------------------------------- resumo
Titulo 'O que fazer'
$dicas.Add('Atualize o driver da placa de rede e, no Gerenciador de Dispositivos > placa > Gerenciamento de energia, desmarque "Permitir que o computador desligue este dispositivo".')
$dicas.Add('No roteador (192.168.3.1): atualize o firmware, coloque a potencia do sinal em Forte e deixe o Wi-Fi 6 ativado.')
$i = 1
foreach ($d in $dicas) { Write-Host ("{0}. {1}" -f $i, $d); $i++ }

Stop-Transcript | Out-Null
Write-Host ''
Write-Host "Relatorio salvo em: $relatorio" -ForegroundColor Green
