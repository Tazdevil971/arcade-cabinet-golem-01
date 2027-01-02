#!/usr/bin/env python3
import json
import logging
import os
import subprocess
from dataclasses import dataclass
from threading import Condition
from time import monotonic
from typing import TypeAlias

from strong_typing.serialization import json_to_object
from watchdog.events import FileSystemEventHandler
from watchdog.observers import Observer

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")


@dataclass
class Platform:
    path: str
    command: str | None
    sources: list[str]
    game_list_path: str | None


@dataclass
class Config:
    settle_timeout: float | None
    skyscraper_exe: str | None
    skyscraper_config: str | None
    platforms: dict[str, Platform]


LOGGER = logging.getLogger("watcher")
CONFIG = json_to_object(Config, json.loads(os.getenv("WATCHER_CONFIG", "{}")))


def skyscraper(*args):
    command = [
        CONFIG.skyscraper_exe or "Skyscraper",
    ]

    if CONFIG.skyscraper_config is not None:
        command.extend(
            [
                "-c",
                CONFIG.skyscraper_config,
            ]
        )

    command.extend(
        [
            "--flags",
            "unattend,nohints",
            "--verbosity",
            "2",
        ]
    )

    command.extend(args)
    LOGGER.info("Running: %s", " ".join(command))

    result = subprocess.run(command, check=False)
    if result.returncode:
        LOGGER.error("Skyscraper exited with status %d", result.returncode)


def skyscraper_for_platform(platform: str, *args):
    extra_args = []

    extra_args.extend(["-i", CONFIG.platforms[platform].path, "-p", platform])

    game_list_path = CONFIG.platforms[platform].game_list_path
    if game_list_path is not None:
        (dir, file) = os.path.split(game_list_path)

        if dir != "":
            extra_args.extend(["-g", dir])

        extra_args.extend(["--gamelistfilename", file])

    skyscraper(*extra_args, *args)


def run_scraper(platform: str, file: str | None):
    extra_args = []
    if file is not None:
        extra_args.append(file)

    for source in CONFIG.platforms[platform].sources:
        skyscraper_for_platform(platform, "-s", source, *extra_args)


def run_vacuum(platform: str):
    skyscraper_for_platform(platform, "--cache", "vacuum")


def run_build_gamelist(platform: str):
    command = CONFIG.platforms[platform].command

    extra_args = []
    if command is not None:
        extra_args.extend(["-e", command])

    skyscraper_for_platform(platform, *extra_args)


Event: TypeAlias = tuple[str, str, str | None]


class EventDebouncer:
    settle_timeout: float
    _global_pending: float
    _pending: dict[Event | None, float]
    _condition: Condition

    def __init__(self, settle_timeout: float = 5.0):
        self.settle_timeout = settle_timeout
        self._pending = {}
        self._condition = Condition()

    def put(self, event: Event):
        with self._condition:
            self._pending[None] = monotonic() + self.settle_timeout * 2
            self._pending[event] = monotonic() + self.settle_timeout
            self._condition.notify_all()

    def pop(self) -> Event | None:
        with self._condition:
            while True:
                now = monotonic()

                # We don't have any pending event, wait indefinetly
                if not self._pending:
                    self._condition.wait(None)
                    continue

                # Retrieve the first ready event
                event, ready_at = min(
                    self._pending.items(),
                    key=lambda item: item[1],
                )

                # It's already done, return it
                if ready_at <= now:
                    del self._pending[event]
                    return event

                # Wait until that one finishes
                self._condition.wait(ready_at - now)


events = EventDebouncer(CONFIG.settle_timeout or 5.0)


class Handler(FileSystemEventHandler):
    platform: str

    def __init__(self, platform):
        self.platform = platform
        events.put((self.platform, "scan", None))
        events.put((self.platform, "delete", None))

    def on_any_event(self, event):
        if event.is_directory:
            if event.event_type == "moved":
                events.put((self.platform, "scan", None))
            elif event.event_type == "deleted":
                events.put((self.platform, "delete", None))
        else:
            if event.event_type == "moved":
                events.put((self.platform, "delete", None))
                events.put((self.platform, "scan", event.dest_path))
            elif event.event_type == "deleted":
                events.put((self.platform, "delete", None))
            elif event.event_type in ("created", "modified", "closed"):
                events.put((self.platform, "scan", event.src_path))


def main():
    LOGGER.info("=== Skyscraper runner ===")
    LOGGER.info("Setting up directories watchers...")
    observer = Observer()

    for name, platform in CONFIG.platforms.items():
        LOGGER.info("Adding platform %s in %s", name, platform.path)
        observer.schedule(Handler(name), str(platform.path), recursive=True)

    observer.start()

    LOGGER.info("Starting main loop")
    try:
        should_vaccum = set()
        should_rebuild = set()

        while True:
            event = events.pop()
            if event is None:
                for name in should_vaccum:
                    run_vacuum(name)

                for name in should_rebuild:
                    run_build_gamelist(name)

                should_vaccum = set()
                should_rebuild = set()

            else:
                (platform, kind, path) = event
                if kind == "scan":
                    run_scraper(platform, path)
                    should_rebuild.add(platform)
                elif kind == "delete":
                    should_vaccum.add(platform)

    finally:
        observer.stop()
        observer.join()


if __name__ == "__main__":
    main()
