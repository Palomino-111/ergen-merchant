/**
 * 函数：dispatch-delivery-order
 * 作用：商家发单给快递100 同城急送（kuaidicom=meituantongcheng）。校验商家归属与订单状态后，
 *       带回调盐下单，成功后回写 provider_task_id / provider_order_id / 运费，
 *       状态转 awaiting_delivery。
 * 触发：商家端 POST {meal_delivery_order_id}（Authorization: Bearer <商家 JWT>）。
 * 鉴权：用户 JWT + merchant.user_id 归属校验；
 *       上游请求用 md5(param + t + KUAIDI100_KEY + KUAIDI100_SECRET) 签名。
 * 涉及：meal_delivery_order / merchant / recipe_order 表、快递100 下单接口；
 *       KUAIDI100_API_URL / KUAIDI100_KEY / KUAIDI100_SECRET / KUAIDI100_CALLBACK_SALT。
 */
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import md5 from "npm:blueimp-md5@2.19.0";
console.info("server started");

// 快递100 接口地址
// 正式环境: https://api.kuaidi100.com/bsamecity/order
// 测试环境: http://e-test.kuaidilab.com/api/bsamecity/order
const KUAIDI100_URL =
  Deno.env.get("KUAIDI100_API_URL") ??
  "http://e-test.kuaidilab.com/api/bsamecity/order";

const DISPATCHABLE_STATUSES = ["awaiting_preparation", "preparing"];
const KUAIDICOM = "meituantongcheng";
const DEFAULT_WEIGHT_KG = "1";
const MAX_REMARK_LENGTH = 255;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function callKuaidi100(param: Record<string, unknown>) {
  const key = Deno.env.get("KUAIDI100_KEY");
  const secret = Deno.env.get("KUAIDI100_SECRET");
  if (!key || !secret) {
    throw new Error("缺少 KUAIDI100_KEY / KUAIDI100_SECRET");
  }
  const t = Date.now().toString();
  const paramJson = JSON.stringify(param);
  const sign = md5(paramJson + t + key + secret).toUpperCase();
  console.log(`kuaidi100 request, t: ${t}, thirdId: ${param.thirdId}`);
  const res = await fetch(KUAIDI100_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      method: "order",
      key,
      t,
      sign,
      param: paramJson,
    }),
  });
  const text = await res.text();
  console.log(`kuaidi100 response: ${text}`);
  if (!res.ok) {
    throw new Error(`快递100 HTTP ${res.status}: ${text}`);
  }
  return JSON.parse(text);
}

Deno.serve(async (req) => {
  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return json({ error: "缺少 Authorization" }, 401);
    }
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const supabase = createClient(supabaseUrl, serviceRoleKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const { meal_delivery_order_id: deliveryOrderId } = await req.json();
    if (!deliveryOrderId) {
      return json({ error: "缺少 meal_delivery_order_id" }, 400);
    }

    const token = authHeader.replace("Bearer ", "");
    const { data: user } = await supabase.auth.getUser(token);
    if (!user?.user) {
      return json({ error: "token 无效或已过期" }, 401);
    }

    const { data: deliveryOrder, error: deliveryOrderError } = await supabase
      .from("meal_delivery_order")
      .select()
      .eq("id", deliveryOrderId)
      .maybeSingle();

    if (deliveryOrderError || !deliveryOrder) {
      return json({ error: "配送单不存在或读取失败" }, 404);
    }

    if (
      deliveryOrder.provider_order_id &&
      deliveryOrder.status !== "cancelled"
    ) {
      return json({
        already_dispatched: true,
        provider_order_id: deliveryOrder.provider_order_id,
        provider_task_id: deliveryOrder.provider_task_id,
        status: deliveryOrder.status,
      });
    }

    if (!DISPATCHABLE_STATUSES.includes(deliveryOrder.status)) {
      return json({ error: `当前状态 ${deliveryOrder.status} 不可发单` }, 409);
    }

    const { data: merchant, error: merchantError } = await supabase
      .from("merchant")
      .select()
      .eq("id", deliveryOrder.merchant_id)
      .maybeSingle();

    if (merchantError || !merchant) {
      return json({ error: "商家不存在" }, 404);
    }
    if (merchant.user_id !== user.user.id) {
      return json({ error: "无权为该商家发单" }, 403);
    }

    // 商家无法直接读取用户的食谱订单，确认配送单归属后只读取关联订单的备注。
    const { data: recipeOrder, error: recipeOrderError } = await createClient(
      supabaseUrl,
      serviceRoleKey,
    )
      .from("recipe_order")
      .select("remark")
      .eq("id", deliveryOrder.recipe_order_id)
      .maybeSingle();
    if (recipeOrderError || !recipeOrder) {
      console.error("读取食谱订单备注失败", recipeOrderError);
      return json({ error: "读取订单备注失败" }, 500);
    }

    const param: Record<string, unknown> = {
      kuaidicom: KUAIDICOM,
      sendManName: merchant.name,
      sendManMobile: merchant.phone,
      sendManProvince: merchant.province,
      sendManCity: merchant.city,
      sendManDistrict: merchant.district,
      sendManAddr: merchant.detailed_address,
      sendManLat: String(merchant.latitude),
      sendManLng: String(merchant.longitude),
      recManName: deliveryOrder.recipient_name,
      recManMobile: deliveryOrder.phone,
      recManProvince: deliveryOrder.province,
      recManCity: deliveryOrder.city,
      recManDistrict: deliveryOrder.district,
      recManAddr: deliveryOrder.detailed_address,
      recManLat: String(deliveryOrder.latitude),
      recManLng: String(deliveryOrder.longitude),
      weight: DEFAULT_WEIGHT_KG,
      price: String(deliveryOrder.total_paid ?? 0),
      goods: [
        {
          type: "食品",
          count: 1,
          name: deliveryOrder.meal_snapshot?.name ?? "外卖",
        },
      ],
      thirdId: deliveryOrder.id,
      orderType: 0,
    };

    const remark = recipeOrder.remark?.trim();
    if (remark) {
      // 截断到快递100允许的长度，避免在表情符号中间截断。
      param.remark = remark.slice(0, MAX_REMARK_LENGTH).replace(
        /[\uD800-\uDBFF]$/,
        "",
      );
    }

    const salt = Deno.env.get("KUAIDI100_CALLBACK_SALT");
    if (!salt) {
      throw new Error("缺少 KUAIDI100_CALLBACK_SALT");
    }
    param.salt = salt;

    const callbackUrl = Deno.env.get("KUAIDI100_CALLBACK_URL");
    if (callbackUrl) {
      param.callbackUrl = callbackUrl;
    }

    const resp = await callKuaidi100(param);
    if (!resp.success || resp.code !== 200 || !resp.data?.orderId) {
      const reason = `${resp.code} ${resp.message}`;
      await supabase
        .from("meal_delivery_order")
        .update({ dispatch_failed_reason: reason })
        .eq("id", deliveryOrder.id);
      return json(
        { error: "发单失败", code: resp.code, detail: resp.message },
        502,
      );
    }

    const { taskId, orderId, discountFee } = resp.data;
    const providerFee =
      discountFee && Number.isFinite(Number(discountFee))
        ? Number(discountFee)
        : null;
    const { error: updateError } = await supabase
      .from("meal_delivery_order")
      .update({
        delivery_provider: "kuaidi100",
        provider_task_id: taskId,
        provider_order_id: orderId,
        provider_status: 0,
        provider_status_desc: "下单成功",
        provider_fee: providerFee,
        dispatched_at: new Date().toISOString(),
        dispatch_failed_reason: null,
        status: "awaiting_delivery",
        updated_at: new Date().toISOString(),
      })
      .eq("id", deliveryOrder.id);

    if (updateError) {
      return json(
        {
          error: "发单已成功但本地落库失败，请用 thirdId 核对后人工补录",
          third_id: deliveryOrder.id,
          provider_order_id: orderId,
          detail: updateError.message,
        },
        500,
      );
    }
    return json({
      provider_order_id: orderId,
      provider_task_id: taskId,
      provider_fee: providerFee,
      status: "awaiting_delivery",
    });
  } catch (err: any) {
    console.error(err);
    return json({ error: "服务器内部错误", detail: err.message }, 500);
  }
});
