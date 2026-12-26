-- 商家自助修改店铺地址。
--
-- 执行环境：Supabase SQL Editor（线上）
-- 可重复执行：create or replace + revoke + grant。
--
-- 与 update_merchant_profile 一样走 security definer 函数，不放开 merchant 表
-- 的 UPDATE 策略：函数只写地址相关列和 updated_at，并且只改 auth.uid()
-- 对应的那一行，避免商家顺手改 is_active、name、phone 等其它列。
--
-- 业务校验与消费端新增/编辑收货地址及
-- lib/page/merchant/edit_address/merchant_address_validation.dart 保持一致：
-- - 省/市/区必填（不能是空白）；
-- - 详细地址必填、不裁剪、不限长度，原样保存；
-- - 经纬度必填、不能为 0；额外校验 finite 与合法范围，防止损坏坐标写库。
--
-- position_source 统一写 GaoDe，与消费端保存地址时的来源一致。

create or replace function public.update_merchant_address(
  p_province text,
  p_city text,
  p_district text,
  p_detailed_address text,
  p_longitude double precision,
  p_latitude double precision
)
returns public.merchant
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_row public.merchant;
begin
  if v_uid is null then
    raise exception '登录已失效，请重新登录' using errcode = '28000';
  end if;

  -- 消费端缺项提示原样复用。区划用 trim 后非空判断；详细地址只判空，
  -- 不 trim、不限长度，纯空格的“详细地址”在消费端也允许保存。
  if p_province is null or p_province !~ '[^[:space:]]'
     or p_city is null or p_city !~ '[^[:space:]]'
     or p_district is null or p_district !~ '[^[:space:]]'
     or p_detailed_address is null or p_detailed_address = '' then
    raise exception '还没填写完整哦!' using errcode = '22023';
  end if;

  if p_longitude is null or p_latitude is null
     or p_longitude = 0 or p_latitude = 0 then
    raise exception '还没填写完整哦!' using errcode = '22023';
  end if;

  if p_longitude = 'NaN'::double precision
     or p_latitude = 'NaN'::double precision
     or p_longitude = 'Infinity'::double precision
     or p_longitude = '-Infinity'::double precision
     or p_latitude = 'Infinity'::double precision
     or p_latitude = '-Infinity'::double precision
     or p_longitude < -180 or p_longitude > 180
     or p_latitude < -90 or p_latitude > 90 then
    raise exception '店铺位置无效，请重新选择' using errcode = '22023';
  end if;

  update public.merchant m
     set province = p_province,
         city = p_city,
         district = p_district,
         detailed_address = p_detailed_address,
         longitude = p_longitude,
         latitude = p_latitude,
         position_source = 'GaoDe',
         updated_at = now()
   where m.user_id = v_uid
  returning m.* into v_row;

  if not found then
    raise exception '没有找到当前账号的店铺' using errcode = 'P0002';
  end if;

  return v_row;
end;
$$;

-- 只有已登录的商家能调用；未登录（anon）一律禁止。
revoke all on function public.update_merchant_address(
  text, text, text, text, double precision, double precision
) from public, anon, authenticated;
grant execute on function public.update_merchant_address(
  text, text, text, text, double precision, double precision
) to authenticated;

-- 让 PostgREST 立刻感知新函数（正常情况下 Supabase 也会自动刷新 schema cache）。
notify pgrst, 'reload schema';
