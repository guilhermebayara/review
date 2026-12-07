"""Errors that are safe to show in the page. They never include document text."""


class AppError(Exception):
    def __init__(self, message: str) -> None:
        super().__init__(message)
        self.message = message
