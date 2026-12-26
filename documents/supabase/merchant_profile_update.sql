-- 商家自助修改店铺名称、联系电话（一期）。
--
-- 执行环境：Supabase SQL Editor（线上）
-- 可重复执行：create or replace + revoke + grant。
--
-- 为什么不直接 .from('merchant').update(...)：
-- merchant 的 RLS 是按行控制的，直连 update 挡不住商家顺手修改地址、经纬度、
-- is_active 等其它列。所以统一走下面这个 security definer 函数：
-- 只写 name / phone / updated_at，并且只改 auth.uid() 对应的那一行。
-- 不要把 merchant 表的 UPDATE 策略放开给客户端。
--
-- 校验规则需与 lib/page/merchant/edit_profile/merchant_profile_validation.dart 保持一致。

create or replace function public.update_merchant_profile(
  p_name text,
  p_phone text
)
returns public.merchant
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_row public.merchant;
  v_name text;
  v_phone text;
  v_existing_phone text;
begin
  if v_uid is null then
    raise exception '登录已失效，请重新登录' using errcode = '28000';
  end if;

  -- 店名：去掉首尾空白，1~30 个字符，不允许换行等控制字符。
  v_name := regexp_replace(p_name, '^[[:space:]]+|[[:space:]]+$', '', 'g');
  if v_name is null or v_name = '' then
    raise exception '店铺名称不能为空' using errcode = '22023';
  end if;
  if v_name ~ '[[:cntrl:]]' then
    raise exception '店铺名称不能包含控制字符' using errcode = '22023';
  end if;
  if char_length(v_name) > 30 then
    raise exception '店铺名称最多 30 个字' using errcode = '22023';
  end if;

  -- 联系电话：忽略空白和连字符，支持手机（可带 +86）、带区号的座机、400/800。
  v_phone := regexp_replace(coalesce(p_phone, ''), '[[:space:]-]', '', 'g');
  v_existing_phone := regexp_replace(coalesce((
    select m.phone from public.merchant m where m.user_id = v_uid
  ), ''), '[[:space:]-]', '', 'g');

  -- 只有号码真的变了才校验：老数据里可能有不合规的号码，
  -- 商家只想改店名时不应该被老号码挡住。
  if v_phone is distinct from v_existing_phone then
    if v_phone = '' then
      raise exception '联系电话不能为空' using errcode = '22023';
    end if;
    if v_phone !~ '^([+]?86)?1[3-9][0-9]{9}$'
       and v_phone !~ '^0[0-9]{9,11}$'
       and v_phone !~ '^[48]00[0-9]{7}$' then
      raise exception '联系电话格式不正确' using errcode = '22023';
    end if;
  end if;

  update public.merchant m
     set name = v_name,
         phone = v_phone,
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
revoke all on function public.update_merchant_profile(text, text)
  from public, anon, authenticated;
grant execute on function public.update_merchant_profile(text, text)
  to authenticated;

-- 让 PostgREST 立刻感知新函数（正常情况下 Supabase 也会自动刷新 schema cache）。
notify pgrst, 'reload schema';
