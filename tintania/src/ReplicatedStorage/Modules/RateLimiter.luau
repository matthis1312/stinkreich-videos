--!strict
-- Token bucket limiter keyed by anything (normally Player). Protects every remote.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: {
		_rate: number,
		_burst: number,
		_buckets: { [any]: { tokens: number, last: number } },
	},
	RateLimiter
))

function RateLimiter.new(ratePerSecond: number, burst: number?): RateLimiter
	return setmetatable({
		_rate = ratePerSecond,
		_burst = burst or math.max(1, ratePerSecond),
		_buckets = {},
	}, RateLimiter)
end

function RateLimiter.Allow(self: RateLimiter, key: any, cost: number?): boolean
	local now = os.clock()
	local bucket = self._buckets[key]
	if not bucket then
		bucket = { tokens = self._burst, last = now }
		self._buckets[key] = bucket
	end
	bucket.tokens = math.min(self._burst, bucket.tokens + (now - bucket.last) * self._rate)
	bucket.last = now
	local price = cost or 1
	if bucket.tokens < price then
		return false
	end
	bucket.tokens -= price
	return true
end

function RateLimiter.Forget(self: RateLimiter, key: any)
	self._buckets[key] = nil
end

return RateLimiter
