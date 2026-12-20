"""Pure state transition policy."""
OPEN = ('pending','in_review','needs_info')
TRANSITIONS = {'pending': {'in_review','verified','rejected','needs_info'},
               'in_review': {'verified','rejected','needs_info'},
               'needs_info': {'pending','rejected'},
               'rejected': {'pending'}, 'verified': {'revoked'}, 'revoked': set()}

def can_transition(current, target):
    return target in TRANSITIONS.get(current,set())
