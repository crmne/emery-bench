# frozen_string_literal: true

# Random numbers that repeat for a seed, the same ones as Python's `random`.
# A Python program drew the order and the cases of the recorded submissions, so
# checking them again needs the same draws. Both languages use the same
# generator, MT19937, and differ in what they make of its bits.
class Draw
  # Ruby seeds small numbers in a way of its own. It uses Python's when another
  # 32 bits with the value 1 lead the seed, and then ignores those.
  def initialize(seed)
    words = [seed.bit_length.fdiv(32).ceil, 1].max
    @random = Random.new(seed + (1 << (32 * words)))
  end

  # Draw as many bits as the limit has, until the number is below it.
  def below(limit)
    loop do
      number = @random.bytes(4).unpack1("L<") >> (32 - limit.bit_length)
      return number if number < limit
    end
  end

  def between(low, high) = low + below(high - low + 1)

  def pick(list) = list[(@random.rand * list.size).floor]

  def shuffle(list)
    list = list.dup
    (list.size - 1).downto(1) do |last|
      other = below(last + 1)
      list[last], list[other] = list[other], list[last]
    end
    list
  end
end
