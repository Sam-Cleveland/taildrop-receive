# Maintainer: Sam Cleveland <scleveland20@liberty.edu>
pkgname=taildrop-receive
pkgver=0.1.0
pkgrel=1
pkgdesc="Receive Taildrop files into ~/Downloads and notify with an Open action"
arch=('any')
url="https://github.com/Sam-Cleveland/taildrop-receive"
license=('MIT')
install="$pkgname.install"
depends=('tailscale' 'libnotify')
optdepends=('dolphin: reveal the received file instead of just opening its folder'
            'xdg-utils: open the containing folder from the notification when Dolphin is unavailable')
source=("$pkgname-$pkgver.tar.gz::$url/archive/v$pkgver.tar.gz")
sha256sums=('a131c4a625089d19a8bef71f4f61ca5efb07a9c37353253362990e02b0818f50')

package() {
	install -Dm755 "$srcdir/$pkgname-$pkgver/$pkgname" "$pkgdir/usr/bin/$pkgname"
	sed 's|@BINDIR@|/usr/bin|' "$srcdir/$pkgname-$pkgver/$pkgname.service" |
		install -Dm644 /dev/stdin "$pkgdir/usr/lib/systemd/user/$pkgname.service"
	install -Dm644 "$srcdir/$pkgname-$pkgver/README.md" "$pkgdir/usr/share/doc/$pkgname/README.md"
	install -Dm644 "$srcdir/$pkgname-$pkgver/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
}
