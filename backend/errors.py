"""The one exception routes and game logic raise to return a JSON error."""


class ApiError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message
