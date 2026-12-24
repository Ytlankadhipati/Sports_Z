"""M5 public service entry points (lazy so pure schemas can be imported alone)."""
def read_metric_bests(*args, **kwargs):
    from .service import read_metric_bests as read
    return read(*args, **kwargs)


def create_from_event(*args, **kwargs):
    from .service import create_from_event as create
    return create(*args, **kwargs)
