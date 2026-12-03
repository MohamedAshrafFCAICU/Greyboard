from __future__ import annotations

import fnmatch
import zipfile
from dataclasses import dataclass, field
from pathlib import Path

import config


class ZipExtractionError(Exception):
    """Raised when ZIP extraction fails due to validation or security issues."""


class RarExtractionError(ZipExtractionError):
    """Raised when RAR extraction fails due to validation or security issues."""

@dataclass
class ZipInventory:
    """Result of extracting and classifying a ZIP submission."""
    submission_id: str
    extract_dir: Path
    code_files: list[Path] = field(default_factory=list)
    text_files: list[Path] = field(default_factory=list)
    skipped_files: list[Path] = field(default_factory=list)

    @property
    def all_supported_files(self) -> list[Path]:
        return self.code_files + self.text_files

    @property
    def total_files(self) -> int:
        return len(self.code_files) + len(self.text_files) + len(self.skipped_files)


def _validate_zip(zip_path: Path) -> None:
    """Pre-extraction security checks on the ZIP archive."""
    if not zip_path.exists():
        raise ZipExtractionError(f"ZIP file does not exist: {zip_path}")

    if not zip_path.suffix.lower() == ".zip":
        raise ZipExtractionError(f"Not a .zip file: {zip_path}")

    if not zipfile.is_zipfile(str(zip_path)):
        raise ZipExtractionError(f"Invalid or corrupted ZIP file: {zip_path}")

    with zipfile.ZipFile(str(zip_path), 'r') as zf:
        members = zf.infolist()

        if len(members) > config.MAX_ZIP_FILE_COUNT:
            raise ZipExtractionError(
                f"ZIP contains {len(members)} files, exceeding limit of "
                f"{config.MAX_ZIP_FILE_COUNT}: {zip_path}"
            )

        total_size = 0
        for member in members:
            member_path = Path(member.filename)
            if member_path.is_absolute() or ".." in member_path.parts:
                raise ZipExtractionError(
                    f"Path traversal detected in ZIP member: {member.filename}"
                )

            if member.filename.lower().endswith(".zip"):
                raise ZipExtractionError(
                    f"Nested ZIP files are not supported: {member.filename} "
                    f"inside {zip_path.name}"
                )

            total_size += member.file_size

            if member.file_size > config.MAX_SINGLE_FILE_BYTES:
                raise ZipExtractionError(
                    f"File '{member.filename}' is {member.file_size:,} bytes, "
                    f"exceeding single-file limit of {config.MAX_SINGLE_FILE_BYTES:,} bytes"
                )

        if total_size > config.MAX_ZIP_SIZE_BYTES:
            raise ZipExtractionError(
                f"Total extracted size ({total_size:,} bytes) exceeds limit of "
                f"{config.MAX_ZIP_SIZE_BYTES:,} bytes — possible zip bomb: {zip_path}"
            )


def _should_skip_directory(dir_name: str) -> bool:
    """Returns True if a directory should be skipped during inventory."""
    return dir_name in config.SKIP_DIRECTORIES or dir_name.startswith(".")


def _should_skip_file(file_path: Path) -> bool:
    """Returns True if a file matches a skip pattern."""
    for pattern in config.SKIP_FILE_PATTERNS:
        if fnmatch.fnmatch(file_path.name, pattern):
            return True
    if file_path.name.startswith("."):
        return True
    return False


def _classify_file(file_path: Path) -> str:
    """Classify a file as 'code', 'text', or 'skip'."""
    if _should_skip_file(file_path):
        return "skip"

    ext = file_path.suffix.lower()

    if ext in config.SUPPORTED_CODE_EXTENSIONS:
        return "code"
    if ext in config.SUPPORTED_DOCUMENT_EXTENSIONS:
        return "text"

    return "skip"


def _inventory_directory(extract_dir: Path) -> tuple[list[Path], list[Path], list[Path]]:
    """
    Recursively walk the extraction directory and classify all files.

    Returns:
        (code_files, text_files, skipped_files)
    """
    code_files: list[Path] = []
    text_files: list[Path] = []
    skipped_files: list[Path] = []

    for item in sorted(extract_dir.rglob("*")):
        if item.is_dir():
            continue

        should_skip = False
        for parent in item.relative_to(extract_dir).parents:
            if parent.name and _should_skip_directory(parent.name):
                should_skip = True
                break
        if should_skip:
            skipped_files.append(item)
            continue

        file_type = _classify_file(item)
        if file_type == "code":
            code_files.append(item)
        elif file_type == "text":
            text_files.append(item)
        else:
            skipped_files.append(item)

    return code_files, text_files, skipped_files



def _find_rar_extractor() -> tuple[str, str] | None:
    """
    Finds a tool to extract RAR files.
    Returns tuple of (tool_type, tool_path) or None.
    tool_type is either '7z' or 'unrar'.
    """
    import shutil
    paths = [
        ("7z", r"C:\Program Files\7-Zip\7z.exe"),
        ("7z", r"C:\Program Files (x86)\7-Zip\7z.exe"),
        ("unrar", r"C:\Program Files\WinRAR\UnRAR.exe"),
    ]
    for tool_type, path in paths:
        if Path(path).exists():
            return tool_type, path

    for cmd in ["7z", "unrar", "7za"]:
        resolved = shutil.which(cmd)
        if resolved:
            tool_type = "7z" if "7z" in cmd else "unrar"
            return tool_type, resolved

    return None


def _validate_rar(rar_path: Path, tool_type: str, tool_path: str) -> None:
    """Pre-extraction security checks on the RAR archive using the available command line tool."""
    if not rar_path.exists():
        raise RarExtractionError(f"RAR file does not exist: {rar_path}")

    import subprocess

    if tool_type == "7z":
        try:
            result = subprocess.run(
                [tool_path, "l", "-slt", str(rar_path)],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                stdin=subprocess.DEVNULL,
                timeout=120,
            )
        except subprocess.TimeoutExpired:
            raise RarExtractionError(
                f"7z timed out listing RAR file (possible password prompt or corruption): {rar_path}"
            )
        if result.returncode != 0:
            raise RarExtractionError(f"7z failed to list RAR file: {result.stderr or result.stdout}")

        stdout_parts = result.stdout.split("----------", 1)
        content_to_parse = stdout_parts[1] if len(stdout_parts) > 1 else result.stdout

        members = []
        current_member = {}
        for line in content_to_parse.splitlines():
            line = line.strip()
            if not line:
                if current_member and "Path" in current_member:
                    members.append(current_member)
                    current_member = {}
                continue
            if "=" in line:
                parts = line.split("=", 1)
                key = parts[0].strip()
                val = parts[1].strip()
                current_member[key] = val
        if current_member and "Path" in current_member:
            members.append(current_member)

        file_members = [m for m in members if m.get("Folder") != "+"]
        if len(file_members) > config.MAX_ZIP_FILE_COUNT:
            raise RarExtractionError(
                f"RAR contains {len(file_members)} files, exceeding limit of "
                f"{config.MAX_ZIP_FILE_COUNT}: {rar_path}"
            )

        total_size = 0
        for m in file_members:
            name = m.get("Path", "")
            if not name:
                continue
            member_path = Path(name)
            if member_path.is_absolute() or ".." in member_path.parts:
                raise RarExtractionError(
                    f"Path traversal detected in RAR member: {name}"
                )

            if any(name.lower().endswith(ext) for ext in config.SUPPORTED_ARCHIVE_EXTENSIONS):
                raise RarExtractionError(
                    f"Nested archives are not supported: {name} inside {rar_path.name}"
                )

            try:
                size = int(m.get("Size", 0))
            except ValueError:
                size = 0
            
            total_size += size

            if size > config.MAX_SINGLE_FILE_BYTES:
                raise RarExtractionError(
                    f"File '{name}' is {size:,} bytes, "
                    f"exceeding single-file limit of {config.MAX_SINGLE_FILE_BYTES:,} bytes"
                )

        if total_size > config.MAX_ZIP_SIZE_BYTES:
            raise RarExtractionError(
                f"Total extracted size ({total_size:,} bytes) exceeds limit of "
                f"{config.MAX_ZIP_SIZE_BYTES:,} bytes — possible zip bomb: {rar_path}"
            )

    elif tool_type == "unrar":
        try:
            result = subprocess.run(
                [tool_path, "vt", str(rar_path)],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                stdin=subprocess.DEVNULL,
                timeout=120,
            )
        except subprocess.TimeoutExpired:
            raise RarExtractionError(
                f"unrar timed out listing RAR file (possible password prompt or corruption): {rar_path}"
            )
        if result.returncode != 0:
            raise RarExtractionError(f"unrar failed to list RAR file: {result.stderr or result.stdout}")

        members = []
        current_member = {}
        for line in result.stdout.splitlines():
            line = line.strip()
            if not line:
                if current_member and "Name" in current_member:
                    members.append(current_member)
                    current_member = {}
                continue
            if ":" in line:
                parts = line.split(":", 1)
                key = parts[0].strip()
                val = parts[1].strip()
                current_member[key] = val
        if current_member and "Name" in current_member:
            members.append(current_member)

        file_members = [m for m in members if m.get("Type") != "Directory"]
        if len(file_members) > config.MAX_ZIP_FILE_COUNT:
            raise RarExtractionError(
                f"RAR contains {len(file_members)} files, exceeding limit of "
                f"{config.MAX_ZIP_FILE_COUNT}: {rar_path}"
            )

        total_size = 0
        for m in file_members:
            name = m.get("Name", "")
            if not name:
                continue
            member_path = Path(name)
            if member_path.is_absolute() or ".." in member_path.parts:
                raise RarExtractionError(
                    f"Path traversal detected in RAR member: {name}"
                )

            if any(name.lower().endswith(ext) for ext in config.SUPPORTED_ARCHIVE_EXTENSIONS):
                raise RarExtractionError(
                    f"Nested archives are not supported: {name} inside {rar_path.name}"
                )

            try:
                size = int(m.get("Size", 0))
            except ValueError:
                size = 0
            
            total_size += size

            if size > config.MAX_SINGLE_FILE_BYTES:
                raise RarExtractionError(
                    f"File '{name}' is {size:,} bytes, "
                    f"exceeding single-file limit of {config.MAX_SINGLE_FILE_BYTES:,} bytes"
                )

        if total_size > config.MAX_ZIP_SIZE_BYTES:
            raise RarExtractionError(
                f"Total extracted size ({total_size:,} bytes) exceeds limit of "
                f"{config.MAX_ZIP_SIZE_BYTES:,} bytes — possible zip bomb: {rar_path}"
            )
    else:
        raise RarExtractionError(f"Unknown RAR extraction tool type: {tool_type}")


def _extract_rar(rar_path: Path, tool_type: str, tool_path: str, extract_dir: Path) -> None:
    """Extracts a RAR archive to the destination directory."""
    import subprocess
    import os

    extract_dir.mkdir(parents=True, exist_ok=True)

    if tool_type == "7z":
        try:
            result = subprocess.run(
                [tool_path, "x", "-y", str(rar_path), f"-o{extract_dir}"],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                stdin=subprocess.DEVNULL,
                timeout=120,
            )
        except subprocess.TimeoutExpired:
            raise RarExtractionError(
                f"7z timed out extracting RAR file (possible password prompt or corruption): {rar_path}"
            )
        if result.returncode != 0:
            raise RarExtractionError(f"7z failed to extract RAR file: {result.stderr or result.stdout}")
        print(f" [>]   Extracted RAR file to {extract_dir} using 7-Zip")

    elif tool_type == "unrar":
        dest_path = f"{extract_dir}{os.sep}"
        try:
            result = subprocess.run(
                [tool_path, "x", "-y", str(rar_path), dest_path],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                stdin=subprocess.DEVNULL,
                timeout=120,
            )
        except subprocess.TimeoutExpired:
            raise RarExtractionError(
                f"unrar timed out extracting RAR file (possible password prompt or corruption): {rar_path}"
            )
        if result.returncode != 0:
            raise RarExtractionError(f"unrar failed to extract RAR file: {result.stderr or result.stdout}")
        print(f" [>]   Extracted RAR file to {extract_dir} using UnRAR")
    else:
        raise RarExtractionError(f"Unknown RAR extraction tool type: {tool_type}")


def extract_zip(zip_path: Path, submission_id: str, work_dir: Path) -> ZipInventory:
    """
    Extract a ZIP or RAR file, validate it, and return an inventory of its contents.

    Args:
        zip_path: Path to the .zip or .rar file.
        submission_id: The submission ID this archive belongs to.
        work_dir: Parent directory where extraction subdirectory will be created.

    Returns:
        ZipInventory with classified file lists.

    Raises:
        ZipExtractionError: If validation fails (zip bomb, path traversal,
                            nested archives, corrupted, etc.)
    """
    suffix = zip_path.suffix.lower()
    print(f" [>] Extracting archive: {zip_path.name} (submission={submission_id})")

    extract_dir = work_dir / f"zip_{submission_id}"
    extract_dir.mkdir(parents=True, exist_ok=True)

    if suffix == ".zip":
        _validate_zip(zip_path)
        with zipfile.ZipFile(str(zip_path), 'r') as zf:
            zf.extractall(str(extract_dir))
            print(f" [>]   Extracted {len(zf.infolist())} entries to {extract_dir}")
    elif suffix == ".rar":
        rar_info = _find_rar_extractor()
        if not rar_info:
            raise RarExtractionError(
                "No RAR extraction tool found (7-Zip or WinRAR/UnRAR must be installed)."
            )
        tool_type, tool_path = rar_info
        _validate_rar(zip_path, tool_type, tool_path)
        _extract_rar(zip_path, tool_type, tool_path, extract_dir)
    else:
        raise ZipExtractionError(f"Unsupported archive format: {suffix}")

    code_files, text_files, skipped_files = _inventory_directory(extract_dir)

    inventory = ZipInventory(
        submission_id=submission_id,
        extract_dir=extract_dir,
        code_files=code_files,
        text_files=text_files,
        skipped_files=skipped_files,
    )

    print(f" [>]   Inventory: {len(code_files)} code, {len(text_files)} text, "
          f"{len(skipped_files)} skipped")

    return inventory


def cleanup_extraction(inventory: ZipInventory) -> None:
    """Remove the temporary extraction directory for a single inventory."""
    import shutil
    try:
        if inventory.extract_dir.exists():
            shutil.rmtree(str(inventory.extract_dir))
            print(f" [>] Cleaned up extraction dir: {inventory.extract_dir}")
    except OSError as e:
        print(f" [!] Failed to clean up {inventory.extract_dir}: {e}")


def cleanup_extractions(inventories: list[ZipInventory]) -> None:
    """Remove all temporary extraction directories."""
    for inv in inventories:
        cleanup_extraction(inv)
