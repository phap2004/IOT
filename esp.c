#include <stdio.h>
#include <string.h>
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "freertos/event_groups.h"
#include "esp_log.h"
#include "esp_adc/adc_oneshot.h"
#include "esp_adc/adc_cali.h"
#include "esp_adc/adc_cali_scheme.h"
#include "esp_wifi.h"
#include "esp_event.h"
#include "nvs_flash.h"
#include "mqtt_client.h"
#include "driver/gpio.h"
#include "wifi_provisioning/manager.h"
#include "wifi_provisioning/scheme_ble.h"
#include "qrcode.h"
#include "esp_ota_ops.h"
#include "esp_http_client.h" // Thường dùng kèm để tải file bin từ server
#include "esp_https_ota.h"   // Thư viện đơn giản hóa việc update qua HTTPS

#define TAG "ENERGY_MONITOR"

// --- CẤU HÌNH HỆ THỐNG ---
#define RELAY_PIN GPIO_NUM_8
#define TOPIC_CONTROL "/sensor/humidity"
#define BUTTON_PIN GPIO_NUM_9
#define SWITCH_PIN GPIO_NUM_3

// Thông số kỹ thuật cho ZMCT103C
#define ADC_UNIT ADC_UNIT_1
#define ADC_CHAN ADC_CHANNEL_4  // GPIO 5 trên ESP32-S3
#define VOLTAGE_DIV_RATIO 1.0f  // Thường 1.0f với ZMCT
#define ZMCT_SENSITIVITY 185.0f // mV/A - calib theo module
#define AC_VOLTAGE 220.0f
#define NOISE_THRESHOLD 0.15f

// --- BIẾN TOÀN CỤC ---
static esp_mqtt_client_handle_t client = NULL;
static adc_oneshot_unit_handle_t adc_handle;
static adc_cali_handle_t cali_handle = NULL;
static float g_offset_mv = 0.0f;
static double g_total_kwh = 0.0;
static int g_relay_state = 0; // 0: Tắt, 1: Bật

static char g_broker_ip[128] = "mqtt://192.168.100.195:1883"; // Fallback nếu chưa lưu NVS

static EventGroupHandle_t wifi_event_group;
const int WIFI_CONNECTED_EVENT = BIT0;

// --- ĐIỀU KHIỂN RELAY ---
void relay_control(int state)
{
    g_relay_state = state; // Giữ logic: 1 là Bật, 0 là Tắt để tính toán điện năng
    gpio_set_level(RELAY_PIN, state ? 0 : 1);

    ESP_LOGW(TAG, ">>> LỆNH ĐIỀU KHIỂN: %s (GPIO 8 = %d)", state ? "BẬT" : "TẮT", state ? 0 : 1);
}

#define PROV_QR_VERSION "v1"
#define PROV_TRANSPORT_BLE "ble"
#define QRCODE_BASE_URL "https://espressif.github.io/esp-jumpstart/qrcode.html"

// --- KHỞI TẠO ADC CALIBRATION ---
static bool adc_calibration_init(adc_unit_t unit, adc_channel_t channel, adc_atten_t atten, adc_cali_handle_t *out_handle)
{
    adc_cali_handle_t handle = NULL;
    esp_err_t ret = ESP_FAIL;
    bool calibrated = false;
#if ADC_CALI_SCHEME_CURVE_FITTING_SUPPORTED
    adc_cali_curve_fitting_config_t cali_config = {
        .unit_id = unit,
        .chan = channel,
        .atten = atten,
        .bitwidth = ADC_BITWIDTH_DEFAULT,
    };
    ret = adc_cali_create_scheme_curve_fitting(&cali_config, &handle);
#endif
    if (ret == ESP_OK)
        calibrated = true;
    *out_handle = handle;
    return calibrated;
}
// --- MQTT EVENT HANDLER ---
static void mqtt_event_handler(void *handler_args, esp_event_base_t base, int32_t event_id, void *event_data)
{
    esp_mqtt_event_handle_t event = event_data;
    if (event_id == MQTT_EVENT_CONNECTED)
    {
        ESP_LOGI(TAG, "MQTT: Da ket noi Broker!");
        esp_mqtt_client_subscribe(client, TOPIC_CONTROL, 0);
    }
    else if (event_id == MQTT_EVENT_DISCONNECTED)
    {
        ESP_LOGW(TAG, "MQTT disconnected! Trying to reconnect...");
        esp_mqtt_client_reconnect(client);
    }
    else if (event_id == MQTT_EVENT_DATA)
    {
        if (event->data_len > 0)
        {
            if (event->data[0] == '1')
            {
                relay_control(1);
            }
            else if (event->data[0] == '0')
            {
                relay_control(0);
            }
        }
    }
}

// --- ĐO DÒNG ĐIỆN RMS ---
float get_rms_current()
{
    long long sum_sq = 0;
    int samples = 1200;
    int raw, mv;

    for (int i = 0; i < samples; i++)
    {
        adc_oneshot_read(adc_handle, ADC_CHAN, &raw);
        adc_cali_raw_to_voltage(cali_handle, raw, &mv);

        float v_real = (float)mv * VOLTAGE_DIV_RATIO;
        float i_inst = (v_real - g_offset_mv) / ZMCT_SENSITIVITY;

        sum_sq += (long long)(i_inst * i_inst * 1000000);
        esp_rom_delay_us(80);
    }
    return sqrtf((float)sum_sq / samples) / 1000.0f;
}

// --- TASK GIÁM SÁT NĂNG LƯỢNG ---
void energy_monitor_task(void *pv)
{
    while (1)
    {
        float i_rms = 0;
        float power = 0;

        if (g_relay_state == 1)
        {
            i_rms = get_rms_current();
            if (i_rms < NOISE_THRESHOLD)
                i_rms = 0;

            power = AC_VOLTAGE * i_rms;
            g_total_kwh += (double)(power / 3600.0 / 1000.0);
        }
        else
        {
            i_rms = 0;
            power = 0;
        }

        ESP_LOGI(TAG, "I = %.2f A | P = %.1f W | Tong = %.5f kWh", i_rms, power, g_total_kwh);
        vTaskDelay(pdMS_TO_TICKS(1000));
    }
}
void switch_monitor_task(void *pv)
{
    int last_state = 1;

    while (1)
    {
        int cur_state = gpio_get_level(SWITCH_PIN);

        if (cur_state != last_state)
        {
            vTaskDelay(pdMS_TO_TICKS(30));
            cur_state = gpio_get_level(SWITCH_PIN);

            if (cur_state != last_state)
            {
                last_state = cur_state;

                if (cur_state == 0)
                {
                    relay_control(1);
                    ESP_LOGI(TAG, "Cong tac CO -> BAT relay");
                }
                else
                {
                    relay_control(0);
                    ESP_LOGI(TAG, "Cong tac MO -> TAT relay");
                }
            }
        }
        vTaskDelay(pdMS_TO_TICKS(10));
    }
}

// --- EVENT HANDLER CHO PROVISIONING, WIFI, IP ---
static void event_handler(void *arg, esp_event_base_t event_base, int32_t event_id, void *event_data)
{
    static int retries = 0;

    if (event_base == WIFI_PROV_EVENT)
    {
        switch (event_id)
        {
        case WIFI_PROV_START:
            ESP_LOGI(TAG, "Provisioning started");
            break;
        case WIFI_PROV_CRED_RECV:
        {
            wifi_sta_config_t *wifi_sta_cfg = (wifi_sta_config_t *)event_data;
            ESP_LOGI(TAG, "Received Wi-Fi credentials"
                          "\n\tSSID     : %s\n\tPassword : %s",
                     (const char *)wifi_sta_cfg->ssid,
                     (const char *)wifi_sta_cfg->password);
            break;
        }
        case WIFI_PROV_CRED_FAIL:
        {
            wifi_prov_sta_fail_reason_t *reason = (wifi_prov_sta_fail_reason_t *)event_data;
            ESP_LOGE(TAG, "Provisioning failed!\n\tReason : %s\n\tPlease reset to factory and retry provisioning",
                     (*reason == WIFI_PROV_STA_AUTH_ERROR) ? "Wi-Fi station authentication failed" : "Wi-Fi access-point not found");
            retries++;
            if (retries >= 10)
            {
                ESP_LOGI(TAG, "Failed to connect with provisioned AP, resetting provisioned credentials");
                wifi_prov_mgr_reset_sm_state_on_failure();
                retries = 0;
            }
            break;
        }
        case WIFI_PROV_CRED_SUCCESS:
            ESP_LOGI(TAG, "Provisioning successful");
            retries = 0;
            break;
        case WIFI_PROV_END:
            wifi_prov_mgr_deinit();
            break;
        default:
            break;
        }
    }
    else if (event_base == WIFI_EVENT)
    {
        switch (event_id)
        {
        case WIFI_EVENT_STA_START:
            esp_wifi_connect();
            break;
        case WIFI_EVENT_STA_DISCONNECTED:
        {
            wifi_event_sta_disconnected_t *disconnected = (wifi_event_sta_disconnected_t *)event_data;
            ESP_LOGI(TAG, "Disconnected. Reason: %d", disconnected->reason);

            if (disconnected->reason == WIFI_REASON_AUTH_EXPIRE ||
                disconnected->reason == WIFI_REASON_AUTH_FAIL ||
                disconnected->reason == WIFI_REASON_4WAY_HANDSHAKE_TIMEOUT ||
                disconnected->reason == WIFI_REASON_NO_AP_FOUND)
            {
                ESP_LOGE(TAG, "Connection failed - probably wrong credential or AP not found");
                if (retries++ > 5)
                {
                    wifi_prov_mgr_reset_provisioning();
                    retries = 0;
                }
            }
            else
            {
                ESP_LOGI(TAG, "Disconnected. Connecting to the AP again...");
                esp_wifi_connect();
            }
            break;
        }
        default:
            break;
        }
    }
    else if (event_base == IP_EVENT && event_id == IP_EVENT_STA_GOT_IP)
    {
        ip_event_got_ip_t *event = (ip_event_got_ip_t *)event_data;
        ESP_LOGI(TAG, "Connected with IP Address:" IPSTR, IP2STR(&event->ip_info.ip));
        xEventGroupSetBits(wifi_event_group, WIFI_CONNECTED_EVENT);

        // Sử dụng broker từ provisioning (hoặc fallback từ NVS)
        ESP_LOGI(TAG, "Using broker: %s", g_broker_ip);
        esp_mqtt_client_config_t mqtt_cfg = {.broker.address.uri = g_broker_ip};
        client = esp_mqtt_client_init(&mqtt_cfg);
        esp_mqtt_client_register_event(client, ESP_EVENT_ANY_ID, mqtt_event_handler, NULL);
        esp_mqtt_client_start(client);
    }
    else if (event_base == PROTOCOMM_TRANSPORT_BLE_EVENT)
    {
        switch (event_id)
        {
        case PROTOCOMM_TRANSPORT_BLE_CONNECTED:
            ESP_LOGI(TAG, "BLE transport: Connected!");
            break;
        case PROTOCOMM_TRANSPORT_BLE_DISCONNECTED:
            ESP_LOGI(TAG, "BLE transport: Disconnected!");
            break;
        default:
            break;
        }
    }
    else if (event_base == PROTOCOMM_SECURITY_SESSION_EVENT)
    {
        switch (event_id)
        {
        case PROTOCOMM_SECURITY_SESSION_SETUP_OK:
            ESP_LOGI(TAG, "Secured session established!");
            break;
        case PROTOCOMM_SECURITY_SESSION_INVALID_SECURITY_PARAMS:
            ESP_LOGE(TAG, "Received invalid security parameters for establishing secure session!");
            break;
        case PROTOCOMM_SECURITY_SESSION_CREDENTIALS_MISMATCH:
            ESP_LOGE(TAG, "Received incorrect username and/or PoP for establishing secure session!");
            break;
        default:
            break;
        }
    }
}

// --- KHỞI TẠO WIFI STA ---
static void wifi_init_sta(void)
{
    ESP_ERROR_CHECK(esp_wifi_set_mode(WIFI_MODE_STA));
    ESP_ERROR_CHECK(esp_wifi_start());
    esp_wifi_set_storage(WIFI_STORAGE_FLASH);
}

// --- LẤY TÊN SERVICE CHO BLE ---
static void get_device_service_name(char *service_name, size_t max)
{
    uint8_t eth_mac[6];
    const char *ssid_prefix = "PROV_";
    esp_wifi_get_mac(WIFI_IF_STA, eth_mac);
    snprintf(service_name, max, "%s%02X%02X%02X",
             ssid_prefix, eth_mac[3], eth_mac[4], eth_mac[5]);
}

// --- IN QR CODE ---
static void wifi_prov_print_qr(const char *name, const char *username, const char *pop, const char *transport)
{
    if (!name || !transport)
    {
        ESP_LOGW(TAG, "Cannot generate QR code payload. Data missing.");
        return;
    }
    char payload[150] = {0};
    if (pop)
    {
        snprintf(payload, sizeof(payload), "{\"ver\":\"%s\",\"name\":\"%s\""
                                           ",\"username\":\"%s\",\"pop\":\"%s\",\"transport\":\"%s\"}",
                 PROV_QR_VERSION, name, username, pop, transport);
    }
    else
    {
        snprintf(payload, sizeof(payload), "{\"ver\":\"%s\",\"name\":\"%s\""
                                           ",\"transport\":\"%s\"}",
                 PROV_QR_VERSION, name, transport);
    }
    ESP_LOGI(TAG, "Scan this QR code from the provisioning application for Provisioning.");
    esp_qrcode_config_t cfg = ESP_QRCODE_CONFIG_DEFAULT();
    esp_qrcode_generate(&cfg, payload);
    ESP_LOGI(TAG, "If QR code is not visible, copy paste the below URL in a browser.\n%s?data=%s", QRCODE_BASE_URL,
             payload);
}

// Hàm xử lý custom data từ app provisioning (nhận IP broker)
static esp_err_t custom_prov_data_handler(uint32_t session_id, const uint8_t *inbuf, ssize_t inlen,
                                          uint8_t **outbuf, ssize_t *outlen, void *priv_data)
{
    if (inbuf && inlen > 0)
    {
        char received_data[128] = {0};
        size_t copy_len = inlen < sizeof(received_data) - 1 ? inlen : sizeof(received_data) - 1;
        memcpy(received_data, inbuf, copy_len);
        received_data[copy_len] = '\0';

        ESP_LOGI(TAG, "Received custom provisioning data: %s", received_data);

        // Giả sử app gửi dạng "192.168.1.6:1883" hoặc "mqtt://192.168.1.6:1883"
        char *uri = received_data;
        if (strncmp(uri, "mqtt://", 7) != 0)
        {
            snprintf(g_broker_ip, sizeof(g_broker_ip), "mqtt://%.*s",
                     (int)(sizeof(g_broker_ip) - 8), uri);
        }
        else
        {
            strncpy(g_broker_ip, uri, sizeof(g_broker_ip) - 1);
            g_broker_ip[sizeof(g_broker_ip) - 1] = '\0';
        }

        ESP_LOGI(TAG, "Updated broker URI: %s", g_broker_ip);
    }

    char *response = strdup("OK");
    if (!response)
    {
        return ESP_ERR_NO_MEM;
    }
    *outbuf = (uint8_t *)response;
    *outlen = strlen(response) + 1;

    return ESP_OK;
}

void app_main(void)
{
    gpio_config_t btn_conf = {
        .pin_bit_mask = (1ULL << BUTTON_PIN),
        .mode = GPIO_MODE_INPUT,
        .pull_up_en = GPIO_PULLUP_ENABLE, // Kích hoạt điện trở kéo lên để chân luôn ở mức 1
    };
    gpio_config(&btn_conf);

    int last_btn_state = 1; // Mặc định là 1 (chưa nhấn)
    // 1. Khởi tạo NVS
    esp_err_t ret = nvs_flash_init();
    if (ret == ESP_ERR_NVS_NO_FREE_PAGES || ret == ESP_ERR_NVS_NEW_VERSION_FOUND)
    {
        ESP_ERROR_CHECK(nvs_flash_erase());
        ret = nvs_flash_init();
    }
    ESP_ERROR_CHECK(ret);

    // 2. Mở NVS handle
    nvs_handle_t my_handle;
    ESP_ERROR_CHECK(nvs_open("storage", NVS_READWRITE, &my_handle));

    // Load broker_ip từ NVS (nếu đã provisioned trước)
    size_t len = sizeof(g_broker_ip);
    if (nvs_get_str(my_handle, "broker_ip", g_broker_ip, &len) == ESP_OK)
    {
        ESP_LOGI(TAG, "Loaded broker from NVS: %s", g_broker_ip);
    }
    else
    {
        ESP_LOGI(TAG, "No broker in NVS, using default fallback");
    }

    // 3. Khởi tạo Relay
    gpio_config_t io_conf = {
        .pin_bit_mask = (1ULL << RELAY_PIN),
        .mode = GPIO_MODE_OUTPUT,
        .pull_up_en = 0,
        .pull_down_en = 0};
    gpio_config(&io_conf);
    relay_control(0);

    // 4. Khởi tạo ADC & Calibration
    adc_oneshot_unit_init_cfg_t unit_cfg = {.unit_id = ADC_UNIT};
    ESP_ERROR_CHECK(adc_oneshot_new_unit(&unit_cfg, &adc_handle));
    adc_oneshot_chan_cfg_t chan_cfg = {.bitwidth = ADC_BITWIDTH_DEFAULT, .atten = ADC_ATTEN_DB_12};
    ESP_ERROR_CHECK(adc_oneshot_config_channel(adc_handle, ADC_CHAN, &chan_cfg));
    adc_calibration_init(ADC_UNIT, ADC_CHAN, ADC_ATTEN_DB_12, &cali_handle);

    // 5. Calib Offset
    ESP_LOGW(TAG, "DANG LAY MAU OFFSET (VUI LONG KHONG BAT TAI)...");
    int raw_init, mv_init;
    float sum_mv = 0;
    for (int i = 0; i < 200; i++)
    {
        adc_oneshot_read(adc_handle, ADC_CHAN, &raw_init);
        adc_cali_raw_to_voltage(cali_handle, raw_init, &mv_init);
        sum_mv += (float)mv_init * VOLTAGE_DIV_RATIO;
        vTaskDelay(pdMS_TO_TICKS(5));
    }
    g_offset_mv = sum_mv / 200.0f;
    ESP_LOGI(TAG, "Offset xac dinh: %.2f mV", g_offset_mv);

    // 6. Khởi tạo Event Loop và Netif
    ESP_ERROR_CHECK(esp_netif_init());
    ESP_ERROR_CHECK(esp_event_loop_create_default());
    esp_netif_create_default_wifi_sta();

    wifi_event_group = xEventGroupCreate();

    // Đăng ký event handlers
    ESP_ERROR_CHECK(esp_event_handler_register(WIFI_PROV_EVENT, ESP_EVENT_ANY_ID, &event_handler, NULL));
    ESP_ERROR_CHECK(esp_event_handler_register(PROTOCOMM_TRANSPORT_BLE_EVENT, ESP_EVENT_ANY_ID, &event_handler, NULL));
    ESP_ERROR_CHECK(esp_event_handler_register(PROTOCOMM_SECURITY_SESSION_EVENT, ESP_EVENT_ANY_ID, &event_handler, NULL));
    ESP_ERROR_CHECK(esp_event_handler_register(WIFI_EVENT, ESP_EVENT_ANY_ID, &event_handler, NULL));
    ESP_ERROR_CHECK(esp_event_handler_register(IP_EVENT, IP_EVENT_STA_GOT_IP, &event_handler, NULL));

    // Khởi tạo WiFi
    wifi_init_config_t cfg_wifi = WIFI_INIT_CONFIG_DEFAULT();
    ESP_ERROR_CHECK(esp_wifi_init(&cfg_wifi));

    // Khởi tạo Provisioning Manager
    wifi_prov_mgr_config_t config_prov = {
        .scheme = wifi_prov_scheme_ble,
        .scheme_event_handler = WIFI_PROV_SCHEME_BLE_EVENT_HANDLER_FREE_BTDM};
    ESP_ERROR_CHECK(wifi_prov_mgr_init(config_prov));

    // Kiểm tra nếu đã provisioned
    bool provisioned = false;
    ESP_ERROR_CHECK(wifi_prov_mgr_is_provisioned(&provisioned));

    if (!provisioned)
    {
        ESP_LOGI(TAG, "Starting provisioning");
        char service_name[16];
        get_device_service_name(service_name, sizeof(service_name));
        wifi_prov_security_t security = WIFI_PROV_SECURITY_0;
        const char *service_key = NULL;
        uint8_t custom_service_uuid[] = {
            0xb4,
            0xdf,
            0x5a,
            0x1c,
            0x3f,
            0x6b,
            0xf4,
            0xbf,
            0xea,
            0x4a,
            0x82,
            0x03,
            0x04,
            0x90,
            0x1a,
            0x02,
        };
        // wifi_prov_scheme_ble_set_service_uuid(custom_service_uuid);
        wifi_prov_mgr_endpoint_create("custom-data");
        wifi_prov_mgr_disable_auto_stop(1000);
        ESP_ERROR_CHECK(wifi_prov_mgr_start_provisioning(security, NULL, service_name, service_key));
        ESP_ERROR_CHECK(wifi_prov_mgr_endpoint_register("custom-data", custom_prov_data_handler, NULL));
        wifi_prov_print_qr(service_name, NULL, NULL, PROV_TRANSPORT_BLE);
    }
    else
    {
        ESP_LOGI(TAG, "Already provisioned, starting Wi-Fi STA");
        wifi_prov_mgr_deinit();
        wifi_init_sta();
    }

    // Chờ kết nối WiFi
    xEventGroupWaitBits(wifi_event_group, WIFI_CONNECTED_EVENT, pdFALSE, pdTRUE, portMAX_DELAY);

    // Lưu broker IP vào NVS (nếu có thay đổi từ provisioning)
    nvs_set_str(my_handle, "broker_ip", g_broker_ip);
    nvs_commit(my_handle);

    // 7. Chạy Task đo năng lượng
    xTaskCreate(
        energy_monitor_task,
        "energy_task",
        4096,
        NULL,
        5,
        NULL);

    while (1)
    {
        // 1. Quét nút bấm nhanh hơn (mỗi 20ms)
        if (gpio_get_level(BUTTON_PIN) == 0)
        {
            // Debounce ngắn lại (20-30ms là đủ)
            vTaskDelay(pdMS_TO_TICKS(20));
            if (gpio_get_level(BUTTON_PIN) == 0)
            {
                relay_control(!g_relay_state);
                ESP_LOGI(TAG, "Nut bam: Phan hoi tuc thi!");

                // Chờ nhả nút nhưng không làm treo các tác vụ khác
                while (gpio_get_level(BUTTON_PIN) == 0)
                {
                    vTaskDelay(pdMS_TO_TICKS(10));
                }
            }
        }

        // 2. Tách biệt phần in Log (dùng biến đếm để in chậm lại)
        static int log_counter = 0;
        if (log_counter++ >= 250)
        { // 250 * 20ms = 5 giây
            ESP_LOGI(TAG, "Device is running...");
            log_counter = 0;
        }

        // 3. Thời gian nghỉ ngắn (20ms) giúp nút bấm cực nhạy
        vTaskDelay(pdMS_TO_TICKS(20));
    }

    // Dòng này sẽ không bao giờ chạy tới vì vòng lặp while trên là vô tận
    nvs_close(my_handle);
}
