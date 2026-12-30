-- Economy.luau
-- pagamento dos empregos, reputacao e desbloqueio
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.GameConfig)

local Economy = {}
local rng = Random.new()

function Economy.job_by_id(id)
	return Config.job_by_id(id)
end

function Economy.unlocked(couple, job)
	return couple.rep >= job.unlock
end

function Economy.add(couple, amount)
	couple.money = math.max(0, couple.money + amount)
end

function Economy.work(couple, job, items, perfect)
	if not job then return nil, "emprego invalido" end
	if not Economy.unlocked(couple, job) then return nil, "emprego bloqueado" end

	local now = os.clock()
	couple._last_work = couple._last_work or 0
	if now - couple._last_work < 1.2 then return nil, "espere um pouco" end
	couple._last_work = now

	items = math.clamp(math.floor(tonumber(items) or 1), 1, job.items)
	local per = rng:NextInteger(job.payMin, job.payMax)
	local payout = per * items
	local rep = job.rep * items
	if perfect then
		payout = math.floor(payout * 1.35)
		rep += 5
	end
	Economy.add(couple, payout)
	couple.rep += rep

	return { payout = payout, rep = rep }
end

return Economy
