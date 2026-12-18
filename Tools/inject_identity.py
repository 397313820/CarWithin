#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
inject_identity.py — 把官方 IPA 里的 MFi 配件认证资源注入到自编译的 IPA

为什么需要：
  源码不包含 certificate.p7b / leaf.cer / private.x963 这三个配件认证文件。
  缺了它们照样能编译，但 App 启动本机 CarPlay 时会提示「需要导入 MFi 身份」，
  连接直接失败。官方 IPA 里包含这三份资源，把它们放回 .app 即可。

用法：
  python inject_identity.py 自编译.ipa 官方1.0.9.ipa 输出.ipa
"""

import os
import sys
import shutil
import tempfile
import zipfile

IDENTITY_FILES = ("certificate.p7b", "leaf.cer", "private.x963")


def find_app_dir(work):
    payload = os.path.join(work, "Payload")
    if not os.path.isdir(payload):
        sys.exit("[X] 不是 IPA 结构：缺 Payload/ 目录")
    apps = [d for d in os.listdir(payload) if d.endswith(".app")]
    if not apps:
        sys.exit("[X] Payload/ 下没有 .app")
    return os.path.join(payload, apps[0])


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        return 2
    built, official, out = sys.argv[1:4]
    for p in (built, official):
        if not os.path.isfile(p):
            sys.exit(f"[X] 文件不存在: {p}")

    work = tempfile.mkdtemp(prefix="ipa-inject-")
    try:
        with zipfile.ZipFile(built) as z:
            z.extractall(work)
        app = find_app_dir(work)
        app_name = os.path.basename(app)
        print(f"[i] 目标 bundle: {app_name}")

        # 从官方包里找同名 app 下的三份资源
        with zipfile.ZipFile(official) as z:
            names = z.namelist()
            prefix = None
            for n in names:
                # 官方包不一定有目录条目，从任意文件路径推断 .app 前缀
                parts = n.split("/")
                if len(parts) >= 3 and parts[0] == "Payload" and parts[1].endswith(".app"):
                    prefix = f"Payload/{parts[1]}/"
                    break
            if not prefix:
                sys.exit("[X] 官方包里没找到 .app 目录")
            injected = []
            for fname in IDENTITY_FILES:
                src_name = prefix + fname
                if src_name not in names:
                    print(f"[!] 官方包里没有 {fname}，跳过")
                    continue
                data = z.read(src_name)
                dst = os.path.join(app, fname)
                with open(dst, "wb") as f:
                    f.write(data)
                injected.append((fname, len(data)))
            if not injected:
                sys.exit("[X] 一个资源都没注入成功")

        for fname, size in injected:
            print(f"[OK] 注入 {fname}  ({size} bytes)")

        if os.path.exists(out):
            os.remove(out)
        count = 0
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            for root, _dirs, files in os.walk(work):
                for f in files:
                    full = os.path.join(root, f)
                    rel = os.path.relpath(full, work)
                    z.write(full, rel)
                    count += 1
        print(f"[OK] 已生成 {out}  ({os.path.getsize(out)/1048576:.2f} MB, {count} 个条目)")
        print("[→] 下一步：用 Sideloadly 载入这个 ipa 签名安装")
    finally:
        shutil.rmtree(work, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
