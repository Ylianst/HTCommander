# Windows 手机远程访问配置

本文按干净上游版本重新整理。HTCommander 在电脑上连接电台并运行网页服务，手机通过浏览器访问电脑上的 HTTPS 入口。网页服务可选择仅绑定本机 IPv4 回环地址，或绑定所有 IPv4 网卡供局域网设备直连；外网 IPv6 访问通过 Caddy HTTPS 反向代理转到本机网页服务。本指南以 IPv6 和 Caddy 为例。

## 连接结构

```text
手机浏览器 -- HTTPS/WSS :443 --> Caddy -- HTTP/WebSocket --> 127.0.0.1:18080 --> HTCommander --> 电台
```

公网只需要到达 Caddy 的 HTTPS 端口。使用同一台电脑上的 Caddy 时，建议在 HTCommander 中勾选“仅允许本机访问”，使服务绑定 `127.0.0.1:18080`；Caddy 仍可通过回环地址访问。此时局域网设备不能直接连接 18080，但可以通过 Caddy 的 HTTPS 域名访问。若需要手机在局域网直接连接电脑 IP，则不要勾选此项。不要把 18080 映射到公网。

## 1. 配置 HTCommander

1. 在电脑上启动 HTCommander，并连接电台。
2. 打开“设置 → 服务端 → 手机远程操控设置”。
3. 设置网页访问密码，至少 12 个字符；不要把密码写入 Caddy 配置文件。
4. 启用网页服务，端口填 `18080`。若 Caddy 和 HTCommander 在同一台电脑上，勾选“仅允许本机访问”；若要让手机直接连接局域网 IP，则保持未勾选。保存。
5. 在电脑浏览器打开 `http://127.0.0.1:18080/`，应显示登录页。登录页使用浏览器首选的受支持语言，默认使用英语。登录成功后应能看到远程电台页面。

若本机无法打开登录页，先检查 HTCommander 是否仍在运行、网页服务是否启用，以及 `18080` 是否被其他程序占用。不要继续排查公网 DNS 或 Caddy，直到本机登录页正常。

## 2. 配置 DNS 和 IPv6

1. 在 DNS 服务商处，为主机记录（根域名 `@`）添加 AAAA 记录，值填写家中路由器当前分配给这台电脑的**公网全局 IPv6 地址**。
2. 若使用 `www` 子域名，为它单独添加 AAAA 记录；否则只使用根域名。
3. 如果 ISP 会更换 IPv6 前缀，配置支持 IPv6 的 DDNS，并确认它会及时更新 AAAA 记录。
4. 从外部网络查询域名的 AAAA 记录，确认其结果与电脑当前可从公网访问的 IPv6 地址一致。不要把 `fe80::` 链路本地地址或 `fd...` ULA 地址填入 DNS。

电脑上执行：

```powershell
Resolve-DnsName bi4apf.asia -Type AAAA
ipconfig
```

DNS 记录能解析只说明名称有地址，不代表路由器、防火墙和 ISP 已允许外部连接。网页服务只监听 IPv4，不会直接接收外网 IPv6；IPv6 请求应由 Caddy 的 443 端口转发到 `127.0.0.1:18080`。启用“仅允许本机访问”后，该回环地址也是 HTCommander 唯一的监听地址。

若电脑启用了 VPN 虚拟网卡，可用以下命令查看 IPv6 默认路由和网卡优先级：

```powershell
Get-NetRoute -AddressFamily IPv6 -DestinationPrefix '::/0' |
  Sort-Object RouteMetric | Format-Table InterfaceAlias,NextHop,RouteMetric
Get-NetIPInterface -AddressFamily IPv6 |
  Sort-Object InterfaceMetric | Format-Table InterfaceAlias,ConnectionState,InterfaceMetric
Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' |
  Sort-Object RouteMetric | Format-Table InterfaceAlias,NextHop,RouteMetric
```

同时查看 IPv4 和 IPv6 默认路由，因为 VPN 可能只接管其中一种地址族。若 VPN 虚拟网卡出现 `::/0` 或 `0.0.0.0/0`，说明相应地址族的默认出站流量可能经 VPN；这不代表公网入站请求也会经 VPN 到达家中电脑。

VPN 虚拟网卡本身不会造成 Windows 的 80 端口绑定错误；但 VPN 的 DNS、默认路由或“阻止本地网络/入站连接”策略可能影响 Caddy 访问 ACME 服务或影响外部访问。可先保持 Caddy 运行，执行以下命令检查 Caddy 所在电脑能否通过 IPv6 访问 ACME 服务：

```powershell
curl.exe -6 -I --connect-timeout 10 https://acme-v02.api.letsencrypt.org/directory
```

如果该检查失败，而断开 VPN 后成功，说明 VPN 的 IPv6 DNS/出站路由策略与证书申请有关；应在 VPN 客户端中配置分流，或允许 Caddy 的 IPv6 出站连接。若该检查成功但手机蜂窝网络仍无法打开域名，应继续检查 DNS AAAA 是否指向当前公网 IPv6、路由器 IPv6 入站防火墙和 Windows 防火墙 TCP 443 规则。查看默认路由只能帮助定位出站路径，不能证明公网入站已通；用手机蜂窝网络测试公网访问，避免把同一台电脑访问自己的公网域名误当作外部连通性验收。

## 3. 配置 Caddy

将本目录的 `gateway/Caddyfile` 复制到 Caddy 可读取的位置。把示例中的 `bi4apf.asia` 改成自己的域名；如果域名不同，必须修改这一行。

配置同时使用 `auto_https disable_redirects` 和 `tls { issuer acme { disable_http_challenge } }`：前者关闭自动 HTTP→HTTPS 重定向，后者关闭 ACME HTTP-01 验证；证书仍通过 TLS-ALPN-01 在 TCP 443 上申请和续期，因此 Caddy 不需要监听端口 80。只设置 `auto_https disable_redirects` 并不能保证 Caddy 不尝试绑定 80 端口。反代上游固定为 `127.0.0.1:18080`；公网只开放 Caddy 的 443 端口，避免把 HTCommander 服务端口映射到公网。

在 Caddyfile 所在目录运行：

```powershell
caddy validate --config .\Caddyfile --adapter caddyfile
caddy run --config .\Caddyfile --adapter caddyfile
```

`caddy validate` 应通过。运行后查看日志，确认 HTTPS 监听已启动且没有 `listen :80` 绑定失败。证书申请使用 TLS-ALPN-01，因此公网 DNS 必须指向此电脑，外部网络也必须能连接本机 TCP 443；家庭路由器和 Windows 防火墙都要允许 TCP 443 入站。路由器需将入站 IPv6 流量放行至运行 Caddy 的电脑，不要误用 IPv4 的 NAT 端口转发代替 IPv6 防火墙放行。若以后改用 DNS-01 验证，需为 DNS 服务商配置对应的 Caddy 插件和 API 凭证；本示例未配置 DNS-01。

如果日志报告无法验证域名，逐项核对：

- AAAA 记录是否仍指向电脑当前的公网 IPv6；
- 路由器是否允许到该电脑 TCP 443 的入站 IPv6 流量；
- Windows 防火墙是否允许 Caddy 接收 TCP 443；
- Caddy 是否正在电脑上运行，以及 VPN 是否改变了 DNS/IPv6 默认路由或阻止了入站连接；
- 域名是否存在冲突的 A/AAAA 记录或 DNS 代理设置。

本配置不要求占用端口 80。若当前 Caddy 仍报 `listen :80`，先确认启动的进程确实读取了这份 Caddyfile，而不是另一个服务、旧配置或 Windows 服务包装器指定的配置。

## 4. 手机访问

手机使用移动网络或另一处 Wi-Fi（不要只在同一局域网测试公网路径），打开：

```text
https://bi4apf.asia/
```

将示例域名换成自己的域名。浏览器应先显示 HTCommander 登录页；输入 HTCommander 中设置的访问密码后进入页面。登录页能打开但页面随后显示断线时，检查 Caddy 是否保持运行、WebSocket 是否通过 HTTPS 代理，以及电脑是否仍能在 `127.0.0.1:18080` 打开服务。

## 5. 快速定位

| 现象 | 检查顺序 |
|---|---|
| 本机 `127.0.0.1:18080` 无法打开 | HTCommander 网页服务开关、密码、端口占用、应用日志 |
| 域名解析不到 IPv6 | AAAA 记录、DDNS 更新状态、DNS 缓存 |
| Caddy 提示端口 80 绑定失败 | 确认使用本仓库 Caddyfile，且站点中保留 `disable_http_challenge`；检查是否仍加载旧配置 |
| Caddy 无法申请证书 | AAAA 地址、入站 TCP 443、路由器 IPv6 防火墙、系统时间 |
| 登录页可开但登录失败 | 确认密码是 HTCommander 的网页访问密码；检查是否错误地直接用 HTTP 从远端提交 |
| 登录成功后反复重连 | 检查 HTTPS 代理 WebSocket、Caddy 日志、电脑 VPN 路由、HTCommander 服务状态 |

## 安全与验收边界

- 使用 HTTPS 访问；不要通过公网 HTTP 发送密码。
- 使用独立且足够长的网页访问密码，不要复用 APRS-IS、Winlink 或 Windows 密码。
- 外网只放行 Caddy 的 TCP 443；不要放行/映射 18080。若 Caddy 在本机，建议启用 HTCommander 的“仅允许本机访问”；需要局域网直连时则保持关闭，并只允许可信局域网访问 18080。
- 网页电台桥接会拒绝超过 64 KiB 的 WebSocket 帧或完整消息，但完整消息大小是在 `dart:io` 重组分片之后才检查；多个未超限的分片仍可能先在内存中组成更大的消息。因此，此限制不是分片消息的总内存上限，也不能完全防止资源耗尽。只向可信用户开放访问；不要把此限制当作可向不可信用户开放服务的依据。
- VPN 虚拟网卡可能改变 DNS 或出站路由，但单凭“启用了 VPN”无法断定它就是故障原因；应结合路由表、DNS 和实际 Caddy 日志判断。
- 本文与本机代理配置需要在目标 Windows 网络上验证；仓库测试无法证明 ISP、家用路由器或公网 IPv6 的可达性。
