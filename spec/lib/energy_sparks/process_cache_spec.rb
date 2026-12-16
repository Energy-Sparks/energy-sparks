# frozen_string_literal: true

require 'energy_sparks/process_cache'

describe EnergySparks::ProcessCache do
  subject(:cache) { described_class.new(max_entries: 2) }

  let(:signature) { [Time.now.utc, 100] }

  describe '#get / #put' do
    it 'returns a stored value for a matching signature' do
      value = Object.new
      cache.put('school-1', signature, value)
      expect(cache.get('school-1', signature)).to equal(value)
    end

    it 'returns nil for an unknown key' do
      expect(cache.get('missing', signature)).to be_nil
    end

    it 'returns nil when the signature has changed' do
      cache.put('school-1', signature, 'old')
      expect(cache.get('school-1', [Time.now.utc + 1, 100])).to be_nil
    end

    it 'returns nil when the signature is nil (entry absent on disk)' do
      cache.put('school-1', signature, 'old')
      expect(cache.get('school-1', nil)).to be_nil
    end

    it 'does not store nil values or nil signatures' do
      cache.put('school-1', signature, nil)
      cache.put('school-2', nil, 'value')
      expect(cache.size).to eq(0)
    end
  end

  describe 'LRU eviction' do
    it 'evicts the least recently used entry beyond the maximum' do
      cache.put('a', signature, 1)
      cache.put('b', signature, 2)
      cache.get('a', signature) # touch 'a' so 'b' becomes least recently used
      cache.put('c', signature, 3)

      expect(cache.get('a', signature)).to eq(1)
      expect(cache.get('b', signature)).to be_nil
      expect(cache.get('c', signature)).to eq(3)
      expect(cache.size).to eq(2)
    end

    it 'replaces an existing key without growing' do
      cache.put('a', signature, 1)
      cache.put('a', signature, 2)
      expect(cache.size).to eq(1)
      expect(cache.get('a', signature)).to eq(2)
    end
  end

  describe '#clear' do
    it 'removes all entries' do
      cache.put('a', signature, 1)
      cache.clear
      expect(cache.size).to eq(0)
    end
  end
end
