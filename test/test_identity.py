"""Use real certificate requests and strict chain verification without a controller."""

import os
from pathlib import Path
import ssl
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
ISSUE = ROOT / "test" / "fixtures" / "project_certificates.lua"


def handshake(work, *, required=False, client=None, ca="root"):
    listener = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    listener.load_cert_chain(work / "initial", work / "serverKey")
    if required:
        listener.load_verify_locations(work / "root")
        listener.verify_mode = ssl.CERT_REQUIRED
    source = ssl.create_default_context(cafile=work / ca)
    source.minimum_version = source.maximum_version = ssl.TLSVersion.TLSv1_2
    if client:
        source.load_cert_chain(work / client, work / (client + "Key"))
    incoming, outgoing = ssl.MemoryBIO(), ssl.MemoryBIO()
    sender = source.wrap_bio(incoming, outgoing, server_hostname="192.0.2.2")
    receiver = listener.wrap_bio(outgoing, incoming, server_side=True)
    for _ in range(10):
        for endpoint in (sender, receiver):
            try:
                endpoint.do_handshake()
            except ssl.SSLWantReadError:
                pass
        if sender.version() and receiver.version():
            sender.write(b"fixture")
            return receiver.read(7)
    raise AssertionError("Handshake did not complete")


class WithoutOpenSSL(unittest.TestCase):
    """The checks a driver makes before OS 3.4.1, against certificates OpenSSL issued."""

    def test_checks(self):
        with tempfile.TemporaryDirectory() as folder:

            def openssl(*command):
                subprocess.run(
                    ["openssl", *command], cwd=folder, check=True, capture_output=True
                )

            new = ["-newkey", "rsa:2048", "-nodes"]
            for name in ("ca", "other"):
                openssl(
                    *["req", "-x509", *new, "-subj", f"/CN={name}", "-days", "2"],
                    *["-keyout", f"{name}.key", "-out", f"{name}.pem"],
                )
            for name, use in (("server", "serverAuth"), ("client", "clientAuth")):
                Path(folder, "extensions").write_text(
                    f"extendedKeyUsage={use}\nsubjectAltName=IP:192.0.2.2\n"
                )
                openssl(
                    *["req", "-new", *new, "-subj", f"/CN={name}"],
                    *["-keyout", f"{name}.key", "-out", "request"],
                )
                openssl(
                    *["x509", "-req", "-in", "request", "-days", "1"],
                    *["-CA", "ca.pem", "-CAkey", "ca.key", "-CAcreateserial"],
                    *["-extfile", "extensions", "-out", f"{name}.pem"],
                )
            paths = [str(ROOT / part / "?.lua") for part in ("test", "src", "vendor")]
            subprocess.run(
                ["luajit", ISSUE.with_name("certificates_without_openssl.lua")],
                cwd=folder,
                check=True,
                env=dict(os.environ, LUA_PATH=";".join(paths) + ";;"),
            )


class ManagedIdentity(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if subprocess.run(
            ["luajit", "-e", 'require("openssl")'], capture_output=True
        ).returncode:
            raise unittest.SkipTest(
                "Install the LuaJIT openssl module for strict certificate checks"
            )
        paths = [str(ROOT / folder / "?.lua") for folder in ("test", "src", "vendor")]
        directory = tempfile.TemporaryDirectory()
        cls.addClassCleanup(directory.cleanup)
        cls.work = Path(directory.name)
        subprocess.run(
            ["luajit", ISSUE],
            cwd=cls.work,
            check=True,
            env=dict(os.environ, LUA_PATH=";".join(paths) + ";;"),
        )

    def test_strict_chain_before_and_after_renewal(self):
        verify = [
            "openssl",
            "verify",
            "-x509_strict",
            "-purpose",
            "sslserver",
            "-CAfile",
            "root",
            "-verify_ip",
        ]
        subprocess.run(
            [*verify, "192.0.2.2", "initial", "renewed"], cwd=self.work, check=True
        )
        wrong = subprocess.run(
            [*verify, "192.0.2.3", "renewed"], cwd=self.work, capture_output=True
        )
        self.assertNotEqual(wrong.returncode, 0)

    def test_server_trust(self):
        self.assertEqual(handshake(self.work), b"fixture")
        with self.assertRaises(ssl.SSLCertVerificationError):
            handshake(self.work, ca="other")

    def test_required_client_identity(self):
        self.assertEqual(
            handshake(self.work, required=True, client="client"), b"fixture"
        )
        with self.assertRaises(ssl.SSLCertVerificationError):
            handshake(self.work, required=True, client="foreign")
        with self.assertRaises(ssl.SSLError) as missing:
            handshake(self.work, required=True)
        self.assertEqual(missing.exception.reason, "PEER_DID_NOT_RETURN_A_CERTIFICATE")
