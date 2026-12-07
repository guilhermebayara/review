import pytest

from app.errors import AppError
from app.pdf.ranges import parse_order, parse_ranges, parse_rects


def test_split_ranges_example():
    assert parse_ranges("1-3, 6, 8-10", 10) == [0, 1, 2, 5, 7, 8, 9]


def test_ranges_keep_duplicates_and_spaces():
    assert parse_ranges("1, 1, 2 - 2", 4) == [0, 0, 1]


@pytest.mark.parametrize(
    "text,message",
    [
        ("", "1-3, 6, 8-10"),
        ("1-3,", "empty entry"),
        ("abc", "not a page"),
        ("0", "start at 1"),
        ("5-2", "5-2 is not valid"),
        ("1-12", "outside this document"),
    ],
)
def test_range_errors_are_clear(text, message):
    with pytest.raises(AppError) as caught:
        parse_ranges(text, 10)
    assert message in caught.value.message


def test_order_rejects_duplicates():
    with pytest.raises(AppError) as caught:
        parse_order("1,1", 3)
    assert "more than once" in caught.value.message


def test_rects_reject_bad_shape():
    with pytest.raises(AppError) as caught:
        parse_rects("1 0 0 10", 2)
    assert "five values" in caught.value.message
