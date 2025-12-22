require 'rails_helper'

RSpec.describe Room, type: :model do
  subject { Room.new(log: log) }
  let(:log) { '' }

  describe '#is_within?' do
    specify do
      expect(subject.is_within?("abcd", "abcde")).to eq(true)
      expect(subject.is_within?("abcde", "abcd")).to eq(false)
      expect(subject.is_within?("boba", "bobba")).to eq(true)
      expect(subject.is_within?("boba", "boat")).to eq(false)
    end
  end

  describe '#subtract' do
    specify do
      expect(subject.subtract("abcd", "abcde")).to eq({'e' => 1})
      expect(subject.subtract("boba", "bobba")).to eq({'b' => 1})
    end
  end

  context 'empty log' do
    it 'shows all no letters' do
      expect(subject.hidden_letters).to eq []
      expect(subject.visible_letters).to eq []
    end
  end

  context 'no flips' do
    let(:log) { 'ABCD' }

    it 'shows all letters' do
      expect(subject.hidden_letters).to eq %w(A B C D)
      expect(subject.visible_letters).to eq []
    end
  end

  context 'flipped "A" and "C"' do
    let(:log) { <<END }
ABCD
Alice+A
Alice+C
END

    it 'shows the remaining letters' do
      expect(subject.hidden_letters).to eq %w(B D)
      expect(subject.visible_letters).to eq %w(A C)
    end
  end

  context 'flipped non-existent letter' do
    let(:log) { <<END }
ABCD
Alice+Z
END

    specify do
      expect { subject.hidden_letters }.to raise_error(LogError, /line 2/)
    end
  end

  context 'make CAB' do
    let(:log) { <<END }
ABCD
Alice+A
Bob+B
Carol+C
Alice:CAB
END

    specify do
      expect(subject.words['Alice']).to eq %w(CAB)
      expect(subject.visible_letters).to eq []
    end
  end

  context 'make CABA' do
    let(:log) { <<END }
ABCD
Alice+A
Bob+B
Carol+C
Alice:CABA
END

    specify do
      expect { subject.visible_letters }.to raise_error(LogError, /line 5/)
    end
  end

  context 'make CAB then ABCD' do
    let(:log) { <<END }
ABCD
Alice+A
Bob+B
Carol+C
Alice:CAB
Alice+D
Bob:ABCD
END

    specify do
      expect(subject.words['Alice']).to eq %w()
      expect(subject.words['Bob']).to eq %w(ABCD)
      expect(subject.visible_letters).to eq []
    end
  end

  context 'longer room' do
    let(:log) { <<END }
ABCDEFG
Alice+A
Bob+B
Carol+C
Alice:CAB
Alice+D
Bob+E
Carol+G
Bob:ABCD
Carol:DEABC
END

    specify do
      expect(subject.words['Alice']).to eq %w()
      expect(subject.words['Bob']).to eq %w()
      expect(subject.words['Carol']).to eq %w(DEABC)
      expect(subject.visible_letters).to eq ['G']
    end
  end

  context 'steal without rearranging' do
    let(:log) { <<END }
ABCDEFG
Alice+A
Bob+B
Carol+C
Alice:CAB
Alice+D
Bob:CABD
END

    specify do
      expect { subject.visible_letters }.to raise_error(/line 7/)
    end
  end

  describe '#flip' do
    let(:room) { Room.new(log: "ABCD") }

    it 'appends a flip command and reveals a hidden letter' do
      result = room.flip('Alice')
      expect(result).to match(/^[A-D]$/)
      expect(room.log.split("\n").last).to eq("Alice+#{result}")

      flipped_letter = result.split('+').last
      expect(room.visible_letters).to include(flipped_letter)
      expect(room.hidden_letters).not_to include(flipped_letter)
    end

    it 'raises when no hidden letters remain' do
      empty_room = Room.new(log: "ABCD\nAlice+A\nAlice+B\nAlice+C\nAlice+D")
      expect { empty_room.flip('Alice') }.to raise_error(LogError, /no hidden letters/i)
    end
  end

  describe '#try_steal' do
    subject(:room) { Room.create!(log: log) }
    let(:log) do
      <<~LOG
        ABCDE
        Alice+A
        Bob+B
        Carol+D
        Alice+E
      LOG
    end
    let(:dictionary) { class_double('Dictionary').as_stubbed_const }

    before do
      allow(dictionary).to receive(:check).and_return(false)
      allow(dictionary).to receive(:check).with('BEAD').and_return(true)
    end

    it 'returns false when the dictionary rejects the word' do
      allow(dictionary).to receive(:check).with('BEAD').and_return(false)
      expect(room.try_steal('BEAD')).to be(false)
    end

    it 'returns false when the word cannot be formed' do
      allow(dictionary).to receive(:check).with('ABCD').and_return(true)
      expect(room.try_steal('ABCD')).to be(false)
    end

    it 'returns false for blank input without hitting the dictionary' do
      expect(dictionary).not_to receive(:check)
      expect(room.try_steal('   ')).to be(false)
    end

    it 'returns false for short words without hitting the dictionary' do
      expect(dictionary).not_to receive(:check)
      expect(room.try_steal('ABS')).to be(false)
    end

    it 'returns true without mutating state when the word can be formed' do
      allow(dictionary).to receive(:check).with('BEAD').and_return(true)
      original_visible = room.visible_letters.dup

      expect(room.try_steal('BEAD')).to be(true)
      expect(room.visible_letters).to eq(original_visible)
    end
  end

  describe '#play_word' do
    subject(:room) { Room.create!(log: log) }
    let(:log) do
      <<~LOG
        ABCDE
        Alice+A
        Bob+B
        Carol+C
      LOG
    end

    it 'returns false when the word cannot be formed' do
      expect(room.play_word('Alice', 'ABCD')).to be(false)
    end

    it 'appends the word to the log when successful' do
      room.visible_letters
      expect {
        room.play_word('Alice', 'CAB')
      }.to change {
        room.reload.log.lines.reject { |line| line.strip.empty? }.size
      }.by(1)

      expect(room.log).to include("Alice:CAB")
    end
  end
end
