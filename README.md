[![CI](https://github.com/rspockframework/rspock/actions/workflows/ci.yml/badge.svg)](https://github.com/rspockframework/rspock/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/rspockframework/rspock/branch/master/graph/badge.svg)](https://codecov.io/gh/rspockframework/rspock)

# RSpock

RSpock is a testing and specification framework built on top of Minitest. It intends to give back productivity to its users with its incredibly simple yet highly expressive specification language.

Note: RSpock is heavily inspired by [Spock](https://github.com/spockframework/spock) for the Groovy programming language.

## Goals

* High readability, expressiveness, maintainability and productivity: Take back your very precious developer time!
* Encourage code reuse through expressive data-driven tests

## Features

* BDD-style code blocks: Given, When, Then, Expect, Cleanup, Where
* Data-driven testing with incredibly expressive table-based Where blocks
* Spock-style implicit assertions: every statement in Then/Expect blocks is an assertion (no assertion API needed)
* Binary operator assertions: `==`, `!=`, `=~`, `!~`, `>`, `<`, `>=`, `<=` with clear error messages
* General statement assertions: bare boolean expressions (e.g. `obj.valid?`, `list.include?(x)`) and negation (`!obj.empty?`) with source-text error messages
* [Exception conditions](#exception-conditions): `raises ExceptionClass` in Then blocks wraps the When block in an exception assertion, with optional capture for property assertions
* [Interaction-based testing](#mocking-with-interactions), i.e. `1 * object.receive("message")` in Then blocks, with optional [return value stubbing](#stubbing-return-values) via `>>`, [exception stubbing](#stubbing-exceptions) via `>> raises(...)`, and [block forwarding verification](#block-forwarding-verification) via `&block`
* (Planned) BDD-style custom reporter that outputs information from Code Blocks
* (Planned) Capture all Then block violations

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'rspock'
```

And then execute:

    $ bundle

Or install it yourself as:

    $ gem install rspock

Add this to the very beginning of your script or application to install the `ASTTransform` hook:

```ruby
require 'ast_transform'
ASTTransform.install
```

If you're in a non-Rails project, add this to your Rakefile to enable the [Truth Table Generator](#truth-table-generator) Rake task:

```ruby
require 'rspock'

spec = Gem::Specification.find_by_name 'rspock'
rakefile = "#{spec.gem_dir}/lib/Rakefile"
load rakefile
```

## Usage

Getting started using RSpock is extremely easy!

```ruby
require 'test_helper'

transform!(RSpock::AST::Transformation)
class MyTest < Minitest::Test
  # Feature Methods go here
end
```

Note: `transform!` is an annotation added by the `ast_transform` module that allows executing AST transformations on the annotated code. See [here](#rspock-syntax-pre-processor) for more info.

### Example With Feature Method and Code Blocks

```ruby
require 'test_helper'

transform!(RSpock::AST::Transformation)
class MyTest < Minitest::Test
  test "adding 1 and 2 results in 3" do
    When "Adding 1 and 2"
    actual = 1 + 2

    Then "We get the expected result 3"
    actual == 3
  end
end
```

### Feature Methods

```ruby
test "adding 1 and 2 results in 3" do
  # Code Blocks go here
end
```

A feature method consists of four main conceptual phases:
- Setup
- Provide a stimulus to the system under test
- Describe the response expected from the system
- Cleanup

The first and last steps are optional, however the stimulus and response phases are always present.

### Code Blocks

| Blocks  | Phases              |
| ------- | ------------------- |
| Given   | Setup               |
| When    | Stimulus            |
| Then    | Response            |
| Expect  | Stimulus + Response |
| Cleanup | Cleanup             |
| Where   | Repeat              |

RSpock has support for each conceptual phase of a feature method. As such, feature methods are structured into Code Blocks, each representing a phase.

See below diagram for how you may arrange code blocks. Any directed path from Start to End is valid.

![](block_graph.png "Block Graph")

#### Given Block

```ruby
Given "An empty Cart and a Product"
cart = Cart.new
product = Product.new
```

The Given block is where you do any special setup for the Feature Method. It otherwise doesn't have any special semantics.

#### When Block

```ruby
When "Adding a product"
cart.add_product(Product.new)
```

The When block describes the stimulus to be applied to the system under test. It is always followed by a Then block.

#### Then Block

```ruby
Then "The product is added to the cart"
!cart.products.empty?
cart.products.size == 1
cart.products.first == product
cart.products.size > 0
```

The Then block describes the response from the stimulus. Following Spock's core model, **every statement is an assertion** unless it's a variable assignment. No assertion API is needed.

**Binary operators** (`==`, `!=`, `=~`, `!~`, `>`, `<`, `>=`, `<=`) produce clear error messages on failure. By convention, the **LHS** operand is the **actual** value and the **RHS** is the **expected** value.

**General statements** (bare boolean expressions like `obj.valid?`, `list.include?(x)`) include the original source text in the error message, so you see exactly which expression failed. **Negation** (`!expr`) is detected automatically.

**Variable assignments** pass through unchanged and execute in source order after the stimulus.

##### Exception Conditions

Use `raises` in a Then block to assert that the preceding When block raises a specific exception:

```ruby
When "Dividing by zero"
1 / 0

Then "An error is raised"
raises ZeroDivisionError
```

To inspect the exception, capture it into a variable:

```ruby
When "Parsing bad input"
JSON.parse("not json")

Then "A parse error is raised with a message"
e = raises JSON::ParserError
e.message.include?("unexpected token")
```

The captured variable is available for further assertions in the same Then block. Exception conditions work with data-driven `Where` blocks as well:

```ruby
When "Parsing invalid input"
JSON.parse(input)

Then "The expected error is raised"
raises expected_error

Where
input          | expected_error
"not json"     | JSON::ParserError
"{invalid"     | JSON::ParserError
```

Only **one** `raises` condition is allowed per Then block, and `raises` is **not supported** in Expect blocks (use a When + Then block instead).

#### Expect Block

The Expect block is useful when expressing the stimulus and the response in one statement is more natural. The same assertion rules apply as in Then blocks — every statement is an assertion unless it's a variable assignment.

For example, let's compare two equivalent ways of describing some behaviour:

##### When + Then
```ruby
When "Calling #abs on a negative number"
actual = -2.abs

Then "Value is positive"
actual == 2
```

##### Using Expect
```ruby
Expect "absolute of -2 is 2"
-2.abs == 2
```

The Expect block supports the full range of assertion expressions:

```ruby
Expect "string matching and predicates"
str =~ /potato/
str.include?("pot")
!str.empty?
str.length > 3
str.length == 6
```

A good rule of thumb is using When + Then blocks to describe methods with side-effects and Expect blocks to describe purely functional methods.

#### Cleanup Block

```ruby
Given "Open the file"
file = File.new("/invalid/file/path") # raises

# other blocks...

Cleanup
file&.close # Use safe navigation operator, since +file+ is nil if an error occurred.
```

The Cleanup block is where you free any resources used by a Feature Method. It runs even if a previous part of the Feature Method produced an exception. This means that Cleanup blocks must be coded defensively so as to not raise `NoMethodError`. A good way to do this in Ruby is demonstrated above by using the `&.` safe navigation operator.

This is also useful to ensure a shared resource is cleaned in between Feature Methods / test runs so as to not leak test state.

#### Where Block

Where blocks have very special semantics in RSpock. They take the form of a data table, for readability.

Take a look at the following Feature Method for an example of how to use it:

```ruby
test "Adding #{a} and #{b} results in #{c}" do
  When "Adding two numbers"
  actual = a + b

  Then "We get the expected result"
  actual == c

  Where
  a  | b  | c
  -1 | -1 | -2
  -1 | 0  | -1
  -1 | 1  | 0
  0  | -1 | -1
  0  | 0  | 0
  0  | 1  | 1
  1  | -1 | 0
  1  | 0  | 1
  1  | 1  | 2
end
```

The first row in the Where block is considered the Header. The names of columns will expose a local variable of the same name in the scope of the Feature Method. The header column names have the same constraints as method names in Ruby. Each other row defines one test case that will be generated, binding each column's data to the appropriate variable.

This effectively creates one version of the Feature Method for each data row. Note how we've listed test cases as if this was a [truth table](#truth-table), ordering them by boolean increment. This makes it very easy to ensure all cases have been covered.

**Note**: Although the Where block is declared last, it is evaluated first. This means that it cannot access local variables previously defined in the test method. It is evaluated in Class scope, so it is possible to use generators or methods for column values, provided they are class methods, not instance methods.

> **Tip**: By convention, the `expected_result` or `output` column should be the rightmost column.

##### Test Name Interpolation

You might have noticed above that the test name contains string interpolations, that's one of the features of RSpock! You can interpolate test names and use Where block header variables to parameterize the test name using the test data.

RSpock also appends each data row's index and source line number to the generated test name (e.g. `... 1 line 15`). This keeps names unique for identical data rows and gives the `-n` selector a stable target for isolating a row (see [Isolating a Where Block row](#isolating-a-where-block-row)).

##### Truth Table

Formatting Where Blocks as a truth table is the recommended way to organize your Where Blocks in RSpock. It makes test cases more maintainable since it creates an order between the different test cases and makes it easier to spot missing or duplicated test cases. It also makes it easier to add a column:
* Add your new column to the left with the first possible value
* Copy all current Where Block's data lines
* For each other possible value for the column you're adding, paste the copied lines
* Fill the new column by iterating over its possible values and you're done!

##### Truth Table Generator

Are you a lazy programmer? Good, so are we!

If you end up in a situation where the code under test has many different inputs / states that make it hard to manually generate a Truth Table, or if you simply want to make sure you don't omit test cases, we got you covered! You can use our truth table generator to generate all the different test cases automatically!

Run the following command, listing columns in the order you want them to appear, and their possible values in the order you want them to be iterated on:

    $ rake rspock:truth_table -- a=-1,0,1 b=-1,0,1 expected_result="'?'"

The above command outputs the following formatted table:

```ruby
a  | b  | expected_result
-1 | -1 | '?'
-1 | 0  | '?'
-1 | 1  | '?'
0  | -1 | '?'
0  | 0  | '?'
0  | 1  | '?'
1  | -1 | '?'
1  | 0  | '?'
1  | 1  | '?'
```

> **Tip**: When generating a truth table, we recommend to include the `expected_result` column with only one possible value, which you can then fill manually. Unless of course all your test cases have the same result, in which case you don't need said column.

###### Escaping Delimiter

You may escape the `,` delimiter, which can be useful when i.e. you're calling a method with multiple arguments to generate or build the data for a certain column.

    $ rake rspock:truth_table -- a=0,1 b="generator(1\, 2)","generator(3\, 4)" expected_result="'?'"

The above command outputs the following formatted table:

```ruby
a | b               | expected_result
0 | generator(1, 2) | '?'
0 | generator(3, 4) | '?'
1 | generator(1, 2) | '?'
1 | generator(3, 4) | '?'
```

### Mocking with Interactions

Interaction-based testing is a testing practice which focuses on the messages sent to objects, rather than their state. It explores how the object(s) under specification interact, through method calls, with their collaborators.

RSpock allows a natural way of expressing these interactions, using the expected method calls as code directly. An example is worth a thousand words here:

```ruby
test "#publish sends a message to all subscribers" do
  Given
  subscriber1 = Subscriber.new
  subscriber2 = Subscriber.new
  publisher = Publisher.new(subscriber1, subscriber2)

  When
  publisher.publish("message")

  Then
  1 * subscriber.receive("message")
  1 * subscriber2.receive("message")
end
```

The above ___Then___ block contains 2 interactions, each of which has 4 parts: the _cardinality_, the _receiver_, the _message_ and its _arguments_. Optionally, an _outcome_ can be specified using the `>>` operator (either a return value or `raises(...)` for exceptions), and _block forwarding_ can be verified using the `&` operator.

```
1 * receiver.message('hello', &blk) >> "result"
|   |          |       |       |       |
|   |          |       |       |       outcome (optional): value or raises(...)
|   |          |       |       block forwarding (optional)
|   |          |       argument(s) (optional)
|   |          message
|   receiver
cardinality
```

Note: Interactions are supported in the ___Then___ block only.

#### Execution Order

Although interactions are _declared_ in the ___Then___ block, they are effectively active _before_ the ___When___ block executes. RSpock ensures the following order:

1. **Before the stimulus** — mock expectations and block captures are installed on the receiver, so they are ready to intercept calls.
2. **Stimulus** — the ___When___ block runs.
3. **After the stimulus** — assertions such as block identity checks run alongside other ___Then___ assertions. Cardinality is verified at teardown.

Simply declare _what_ should happen in a natural order — RSpock handles the _when_.

#### Cardinality

The cardinality of an interaction describes how often a method is expected to be called. It can be a fixed number of times, or a range.

```ruby
1 * receiver.message('hello')       # exactly once
0 * receiver.message('hello')       # must never be called
(1..3) * receiver.message('hello')  # between one and three times (inclusive)
(1...4) * receiver.message('hello') # between one and four times (exclusive) => same as (1..3) above
(1.._) * receiver.message('hello')  # at least once
(_..3) * receiver.message('hello')  # at most three times
_ * receiver.message('hello')       # any number of calls, including zero
```

#### Receiver

The receiver describes which object is expected to receive the method call.

```ruby
1 * subscriber.receive('hello') # a call to 'subscriber'
```

#### Message

The message of an interaction describes which method is expected to be called on the receiver.

```ruby
1 * subscriber.receive('hello') # a method named 'receive'
```

#### Arguments

The arguments of an interaction describe which arguments of the method call are expected.

```ruby
1 * subscriber.receive('hello') # an argument that is equal to the String 'hello'
```

#### Stubbing Return Values

Interactions can be combined with return value stubbing using the `>>` operator. This is useful when the code under test relies on the return value of a collaborator method.

```ruby
1 * subscriber.receive("hello") >> "ok"
```

The `>>` operator is placed at the end of the interaction and specifies the value that the method call will return. This means you can set up expectations _and_ stub return values in a single, expressive statement.

```ruby
class Service
  # ...

  def initialize(repository)
    @repository = repository
  end

  def foo(param)
    # ...
    result = @repository.bar(param)
    # Do something with +result+ ...

    result
  end
end

test "Service#bar" do
  Given
  repository = Repository.new
  service = Service.new(repository)

  When
  result = service.foo(42)

  Then
  1 * repository.foo(42) >> { name: "item", status: "active" }
  result == "active"
end
```

The return value can be any expression — a literal, a variable, or a complex object:

```ruby
1 * repository.find(42) >> "result"          # a String
1 * repository.all >> [item1, item2]         # an Array
1 * service.call >> { status: :ok }          # a Hash
_ * cache.fetch("key") >> expensive_result   # a variable
```

**Note**: Without `>>`, an interaction sets up an expectation only (the method will return `nil` by default). Use `>>` when the code under test depends on the return value.

#### Stubbing Exceptions

When the code under test needs a collaborator to raise an exception, use `>> raises(...)` instead of a return value. This sets up the mock to raise the given exception when called.

```ruby
test "#fetch raises when the record is not found" do
  Given
  repository = mock
  service = Service.new(repository)

  When
  service.fetch(42)

  Then
  1 * repository.find(42) >> raises(RecordNotFound)
end
```

You can also pass a message or an exception instance:

```ruby
1 * repository.find(42) >> raises(RecordNotFound, "not found")  # class + message
1 * repository.find(42) >> raises(RecordNotFound.new("not found"))  # instance
```

This works with all interaction features — cardinality, arguments, and ranges:

```ruby
(1..3) * service.call(anything) >> raises(TimeoutError)
```

**Note**: Without `raises(...)`, the `>>` operator stubs a return value. With `raises(...)`, it stubs an exception instead.

#### Block Forwarding Verification

When the code under test forwards a block (or proc) to a collaborator, you may want to verify that the _exact_ block was passed through. RSpock supports this with the `&` operator in interactions, performing an identity check on the block reference.

```ruby
test "#frame forwards the block to CLI::UI.frame" do
  Given "a block to forward"
  my_block = proc { puts "hello" }

  When "we call frame with that block"
  @ui.frame("Build", &my_block)

  Then "the block was forwarded to cli_ui.frame"
  1 * @cli_ui.frame("Build", to: @out, &my_block)
end
```

**Note**: Inline blocks (`do...end` or `{ }`) are not supported in interactions and will raise an `InteractionError`. Use a named proc or lambda variable with `&` instead, since block forwarding verification requires a reference to compare against.

#### Why Interactions Don't Support Block Yielding

In Groovy Spock, you can make a mocked method yield its block via closure-based interaction responses. RSpock intentionally omits this. The `>>` operator stubs a return value only — it does not invoke the block argument passed to the mocked method.

This is a deliberate design choice. If your test requires a mock to yield a block, it typically indicates one of two design smells:

1. **The unit under test is doing too much.** A method that passes a block to a collaborator and then depends on that block's side effects to function correctly has too much coupling between the block body and the surrounding logic. Split the block's work into a separate, independently testable step.

2. **The interaction boundary is in the wrong place.** If the block reads from IO, mutates state, or produces a return value that the caller depends on, the mock boundary cuts through the middle of a single responsibility. Restructure so the mock boundary sits between responsibilities, not within one.

**Example: the better pattern**

Suppose you have a method that wraps work in a block-based collaborator:

```ruby
# Tightly coupled — block body depends on IO and collaborator
def handle_spin(label, io)
  @ui.with_spinner(label) do
    drain_lines(io)  # block reads from IO; impossible to mock without yielding
  end
end
```

Testing this requires the mock to yield the block, otherwise `drain_lines` never runs and the IO stream is left unread. The fix is to separate the two concerns:

```ruby
# Decoupled — each step is independently testable
def handle_spin(label, io)
  success = drain_lines(io)
  success ? @ui.ok(label) : @ui.fail(label)
end
```

Now `drain_lines` can be tested in isolation with a real IO (e.g. `StringIO`), and the UI interaction is a simple mock expectation with no block involved:

```ruby
test "reports ok after draining" do
  When "handle_spin completes"
  handle_spin("Fetching", io)

  Then "ok is called"
  1 * @ui.ok("Fetching")
end
```

This produces tests that are simpler, more explicit, and less coupled to implementation details. The constraint is the feature.

## Debugging

Debugging just works. The transformed code is emitted line-aligned — every statement occupies its original source line — so backtraces, failure messages, `break file:line` breakpoints, and debugger display (Pry, byebug, debug.rb) all point at the file you wrote, with no filtering or mapping layer in between. The transformed files under `tmp/ast_transform` are a pure debugging artifact: their line numbers match your source exactly.

One documented oddity: interaction setups in a `Then` block execute *before* the `When` body (see [Execution Order](#execution-order)), so stepping through a test with interactions jumps from the interaction lines back up to the `When` line once.

### Isolating a Where Block row

Each `Where` data row generates a separate test whose name embeds the row's index and source line number (e.g. `... 1 line 15`), so isolating a row is standard Minitest:

* **Newly failing row:** copy the rerun command printed with the failure (the test name embeds the row line), add a plain `binding.pry` (or `debugger`) in the test body, and run it. It fires exactly once, for that row, with the column values inspectable as locals.
* **Chosen row by position:** run with `-n` and a regex on the row's line number from your editor gutter, e.g. `-n /line_15/`.
* **Chosen row by meaning:** use a conditional break on the column locals themselves, e.g. `binding.pry if input == "not json"` — this survives row reordering.

Note: a source-line *breakpoint* on a data row cannot isolate that row's run — the Where table is evaluated once, in class scope, when tests are defined. Name-selection is the row-isolation mechanism.

## More info

### RSpock Syntax Pre-Processor

```ruby
transform!(RSpock::AST::Transformation)
class MyTest < Minitest::Test
  # ...
end
```

RSpock, although having valid Ruby syntax, has different semantics in certain contexts, so that we can offer a more expressive and readable syntax. As such, we perform AST transformations on the code to produce semantically valid-in-context Ruby code.

This is achieved by the `transform!` "method call" above. This doesn't actually call anything, it instead is an annotation exposed by the `ast_transform` module that picks up whatever AST transformations are passed as arguments and runs them before compilation into Ruby instructions. The transformations required by RSpock are encapsulated in `RSpock::AST::Transformation`.

### Using RSpock Alongside Regular Minitest Tests

Although we strongly encourage being consistent in your code bases and using only RSpock Tests in the same test file, we understand that there might be a transition period until all tests in a file can be migrated to using RSpock.

To that effect, we support disabling the `strict` mode on the `transform!` annotation:

```ruby
transform!(RSpock::AST::Transformation.new(strict: false))
class MyTest < Minitest::Test
  test "non-RSpock tests work" do
    assert_equal true, true
  end

  test "RSpock tests also work" do
    Expect
    1 + 2 == 3
  end
end
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `bundle exec rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

If you use the [d3mlabs dev tool](https://github.com/d3mlabs/dev), `dev up` provisions the pinned Ruby (see `.ruby-version`) with a per-project shadowenv, and `dev test` runs the suite — plain Bundler as above works just as well.

The gem's dependencies are declared in `dependencies.rb`: the `runtime` group is what the gem runs on, the other groups are this repo's tooling. `dev deps update` renders them into the two `# dev:…` regions of `rspock.gemspec` (dependencies and files), writes `Gemfile`, and locks `Gemfile.lock`; all three are committed, so `bundle install` and `gem build rspock.gemspec` need no dev. To add or move a dependency, edit `dependencies.rb` and run `dev deps update`; everything in the gemspec outside the regions is edited by hand.

To install this gem onto your local machine, run `bundle exec rake install`.

## Releasing a New Version

There are two ways to create a release. Both require that `version.rb` has already been updated, `CHANGELOG.md` has been updated, and changes have been merged to main.

### Via GitHub UI

1. Update `VERSION` in `lib/rspock/version.rb` and run `bundle install` to regenerate `Gemfile.lock`
2. Move the `[Unreleased]` section in `CHANGELOG.md` to a new version heading with today's date (e.g. `## [2.4.0] - 2026-03-01`) and add a fresh empty `[Unreleased]` section above it. Update the comparison links at the bottom of the file.
3. Commit, open a PR, and merge to main
4. Go to the repo on GitHub → **Releases** → **Draft a new release**
5. Enter a new tag (e.g. `v2.4.0`), select `main` as the target branch
6. Add a title and release notes (GitHub can auto-generate these from merged PRs)
7. Click **Publish release**

### Via CLI

1. Update `VERSION` in `lib/rspock/version.rb` and run `bundle install` to regenerate `Gemfile.lock`
2. Move the `[Unreleased]` section in `CHANGELOG.md` to a new version heading with today's date and add a fresh empty `[Unreleased]` section above it. Update the comparison links at the bottom of the file.
3. Commit, open a PR, and merge to main
4. Tag and push:
   ```
   git checkout main && git pull
   git tag v2.0.0
   git push origin v2.0.0
   ```

In both cases, the [release workflow](.github/workflows/release.yml) validates that the tag matches `version.rb`, builds the gem, and publishes it to [rubygems.org](https://rubygems.org) via [Trusted Publishing](https://guides.rubygems.org/trusted-publishing/) (no API key needed). If there's a mismatch, the workflow fails before publishing.

### One-time setup

Configure the gem as a trusted publisher on rubygems.org so that the release workflow can publish automatically. See the [Trusted Publishing guide](https://guides.rubygems.org/trusted-publishing/pushing-a-new-gem-with-a-trusted-publisher/) for details.

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/rspockframework/rspock. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [Contributor Covenant](http://contributor-covenant.org) code of conduct.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the RSpock project’s codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/jpduchesne/rspock/blob/master/CODE_OF_CONDUCT.md).
