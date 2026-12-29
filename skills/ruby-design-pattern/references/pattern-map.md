# GoF Pattern Map for Ruby and Rails

This reference maps the 22 patterns presented in Alexander Shvets, *Dive Into Design Patterns* (2019), to this repository's Ruby/Rails design system. The book uses language-neutral pseudocode. These mappings are adaptations, not one-to-one prescriptions.

A missing standalone pattern document is deliberate unless there is a concrete reusable implementation contract. Do not create one merely to make the catalogue match the GoF list.

## Creational patterns

| Pattern | Problem | Ruby/Rails fit and existing guidance |
|---|---|---|
| Factory Method | A creator delegates product construction to a variable creation method. | Use a factory method when a stable workflow needs context-selected products. Existing factory pattern; avoid wrapping one ordinary constructor. |
| Abstract Factory | A client needs compatible families of related products. | Inject a factory that creates a coherent provider-specific set. Compose Adapter and dependency injection; no separate template is required by default. |
| Builder | Construction has meaningful stages or multiple representations. | Use for staged report, document, or aggregate construction. Existing builder pattern; keyword arguments suffice for simple objects. |
| Prototype | A configured instance is copied to create a similar object. | Prefer immutable configuration or an explicit copy method. Ruby dup/clone are not automatically deep copies. |
| Singleton | Exactly one instance is shared through a global access point. | Use only for a genuinely process-scoped object with controlled lifecycle. Prefer injection; process-local state is not distributed coordination. |

## Structural patterns

| Pattern | Problem | Ruby/Rails fit and existing guidance |
|---|---|---|
| Adapter | An interface does not match the client's expected contract. | Translate vendor inputs, outputs, exceptions, and semantics behind an application-owned protocol. Existing Adapter and external API client patterns. |
| Bridge | Independent dimensions of abstraction and implementation must vary separately. | Compose a high-level role with a replaceable implementation when inheritance would cause a class-combination explosion. Use composition and dependency injection; do not confuse with Adapter. |
| Composite | Clients should treat a leaf and a tree/group uniformly. | Model a real recursive domain structure with a narrow component protocol. No standalone template; use only for a true tree. |
| Decorator | Add responsibilities around an object without changing its class. | Wrap a stable protocol with independently composable behavior. Existing Decorator pattern; preserve contract and make order explicit. |
| Facade | Simplify access to a complex subsystem. | Expose a small use-case entry point over repeated coordination. Existing Facade, application-service, and service-composition patterns; guard against god objects. |
| Flyweight | Share common intrinsic state across many objects to reduce memory use. | Share immutable metadata only after profiling identifies memory pressure. Use performance-investigation/value-object guidance; no dedicated template. |
| Proxy | Control, delay, cache, or mediate access to a real subject. | Use a wrapper with the same protocol for a justified lazy/access-control/remote boundary. No standalone template; do not hide remote latency or failure. |

## Behavioral patterns

| Pattern | Problem | Ruby/Rails fit and existing guidance |
|---|---|---|
| Chain of Responsibility | Several handlers can process a request in sequence. | Use an explicit pipeline with defined order, short-circuiting, and terminal behavior. Rack middleware is a native request pipeline; avoid a generic chain for a small conditional. |
| Command | A request needs an object representation and lifecycle. | Use a command when an operation needs queuing, retries, auditing, scheduling, or undo. Existing Command Object pattern; Active Job may provide execution lifecycle. Idempotency remains explicit. |
| Iterator | Traverse a collection without exposing representation. | Prefer Enumerable, Enumerator, and lazy iteration. Custom iterators are for specialized traversal only. |
| Mediator | Colleagues are coupled through many-to-many interactions. | Use a focused coordinator for a real workflow. Existing service-composition/application-service patterns may be enough; avoid a central god object. |
| Memento | Capture and restore state without exposing internals. | Use explicit immutable snapshots for undo/draft/restore. No dedicated template; define copy depth, versioning, retention, and side-effect limits. |
| Observer | Dependents are notified when a subject changes. | Use explicit domain events or ActiveSupport::Notifications when useful. In-process notifications are not durable distributed delivery. |
| State | Behavior depends on current state and transitions. | Use state objects when state-specific behavior spreads across branches. Existing State Object pattern; preserve transition and persistence safeguards. |
| Strategy | Interchangeable algorithms implement the same operation. | Inject a strategy when variants have meaningful independent policy or complexity. Existing Strategy Object pattern; do not extract trivial branches. |
| Template Method | A stable algorithm skeleton delegates selected steps to subclasses. | Use a base class only when sequence is invariant and hooks deliberate. ruby-oop owns hook/inheritance constraints; prefer Strategy/composition for runtime variation. |
| Visitor | Add operations over a stable set of element types. | Consider for ASTs or stable trees with multiple independent operations. No dedicated template; explicit dispatch may be simpler for small closed sets. |

## Additional Ruby/Rails patterns in this repository

These are useful repository patterns, not members of the 22-pattern list above, and should not be attributed to the book as GoF patterns:

- Value Object
- Service Object and Application Service
- Command Object
- Policy Object
- Specification
- Null Object
- Repository
- Dependency Injection
- External API Client
- Service Composition
- Bounded Concurrency
- Performance Investigation

Use the existing pattern catalogue and owning skill for their implementation contracts. Repository conventions and task evidence outrank pattern labels.

## Common comparisons

- Factory Method vs Abstract Factory: one variable product-creation hook versus a family of compatible products.
- Factory vs Builder: selecting/creating a product versus coordinating staged construction.
- Adapter vs Facade: changing an incompatible interface versus simplifying a subsystem API.
- Adapter vs Proxy: translating a contract versus preserving a contract while controlling access.
- Decorator vs Proxy: adding responsibilities versus controlling access or lifecycle.
- Bridge vs Adapter: designing independent dimensions to vary versus reconciling existing interfaces.
- Strategy vs State: selecting an algorithm versus delegating behavior based on current state and transitions.
- Strategy vs Template Method: composition/delegation versus inheritance/overridable steps.
- Observer vs Mediator: one-to-many notification versus coordination among colleagues.
- Composite vs Decorator: part-whole tree composition versus wrapping one component.
- Command vs Service Object: a request object with a useful lifecycle versus an application workflow object; they may overlap but are not synonyms.

## Pattern restraint

Do not use this map as a checklist to implement all 22 patterns. It exists to improve recognition and comparison. A direct method, Ruby callable, Enumerable pipeline, Rails middleware, or existing domain object is preferable whenever it expresses the required behavior with less indirection.
