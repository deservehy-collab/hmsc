package com.hmall.es;

import cn.hutool.core.bean.BeanUtil;
import cn.hutool.json.JSONUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.hmall.common.utils.CollUtils;
import com.hmall.domain.po.Item;
import com.hmall.domain.po.ItemDoc;
import com.hmall.service.IItemService;
import lombok.extern.slf4j.Slf4j;
import org.apache.http.HttpHost;
import org.elasticsearch.action.bulk.BulkRequest;
import org.elasticsearch.action.delete.DeleteRequest;
import org.elasticsearch.action.get.GetRequest;
import org.elasticsearch.action.get.GetResponse;
import org.elasticsearch.action.index.IndexRequest;
import org.elasticsearch.action.search.SearchRequest;
import org.elasticsearch.action.search.SearchResponse;
import org.elasticsearch.action.update.UpdateRequest;
import org.elasticsearch.client.RequestOptions;
import org.elasticsearch.client.RestClient;
import org.elasticsearch.client.RestHighLevelClient;
import org.elasticsearch.common.xcontent.XContentType;
import org.elasticsearch.index.query.BoolQueryBuilder;
import org.elasticsearch.index.query.QueryBuilders;
import org.elasticsearch.search.aggregations.AggregationBuilders;
import org.elasticsearch.search.aggregations.Aggregations;
import org.elasticsearch.search.aggregations.bucket.terms.Terms;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.io.IOException;
import java.util.List;

//启动整个Spring容器，并使用local环境，用于连接数据库
@SpringBootTest(properties = "spring.profiles.active=local")
@Slf4j
public class DocumentTest {

    private RestHighLevelClient client;
    @Autowired
    private IItemService itemService;

    @Test
    public void testConnection() {
        System.out.println("client = " + client);
    }

    @Test
    public void testAddDocument() throws IOException {
        //1.根据id查询商品数据
        Item item = itemService.getById(1001L);
        //2.转换商品数据为文档类型
        ItemDoc itemDoc = BeanUtil.copyProperties(item, ItemDoc.class);
        //3.将ItemDoc转为JSON
        String doc = JSONUtil.toJsonStr(itemDoc);

        //4.准备Request对象
        IndexRequest request = new IndexRequest("items").id(itemDoc.getId());
        //5.准备请求参数(JSON文档)
        request.source(doc, XContentType.JSON);
        //6.发送请求
        client.index(request, RequestOptions.DEFAULT);
        System.out.println("新增文档成功：" + doc);
    }

    @Test
    public void testGetDocumentById() throws IOException {
        //1.创建Request对象
        GetRequest request = new GetRequest("items", "1001");
        //2.发送请求
        GetResponse response = client.get(request, RequestOptions.DEFAULT);
        //3.解析响应结果
        String json = response.getSourceAsString();
        ItemDoc itemDoc = JSONUtil.toBean(json, ItemDoc.class);
        System.out.println("itemDoc = " + itemDoc);
    }

    @Test
    public void testDeleteDocument() throws IOException {
        //1.创建Request对象
        DeleteRequest request = new DeleteRequest("items", "1001");
        //2.发送请求
        client.delete(request, RequestOptions.DEFAULT);
    }

    @Test
    public void testUpdateDocument() throws IOException {
        //1.创建Request对象
        UpdateRequest request = new UpdateRequest("items", "1001");
        //2.准备请求参数
        request.doc(
                "price", 58800,
                "commentCount", 1
        );
        //3.发送请求
        client.update(request, RequestOptions.DEFAULT);
    }

    @Test
    public void testLoadItemDocs() throws IOException {
        //分页查询参数
        int pageNo = 1, pageSize = 1000;
        while (true) {
            //分页查询商品信息
            Page<Item> page = itemService.lambdaQuery().eq(Item::getStatus, 1).page(new Page<Item>(pageNo, pageSize));
            //非空判断
            List<Item> itemList = page.getRecords();
            if (CollUtils.isEmpty(itemList)) {
                return;
            }
            log.info("当前加载第 {} 页数据，加载 {} 条", pageNo, itemList.size());

            //1.准备Request对象
            BulkRequest bulkRequest = new BulkRequest("items");
            //2.准备参数，添加多个IndexRequest
            for (Item item : itemList) {
                //2.1.转换文档类型ItemDoc
                ItemDoc itemDoc = BeanUtil.copyProperties(item, ItemDoc.class);
                //2.2.准备IndexRequest
                IndexRequest indexRequest = new IndexRequest("items")
                        .id(itemDoc.getId())
                        .source(JSONUtil.toJsonStr(itemDoc), XContentType.JSON);
                //2.3.将新增Request添加到BulkRequest对象
                bulkRequest.add(indexRequest);
            }
            //3.发送请求
            client.bulk(bulkRequest, RequestOptions.DEFAULT);
            //4.翻页
            pageNo++;
        }
    }

    @Test
    public void testAgg() throws IOException {
        //1.创建Request
        SearchRequest request = new SearchRequest("items");
        //2.准备请求参数
        BoolQueryBuilder bool = QueryBuilders.boolQuery()
                .filter(QueryBuilders.termQuery("category", "手机"))
                .filter(QueryBuilders.rangeQuery("price").gte(200000));
        request.source().query(bool).size(0);
        //3.聚合参数
        request.source().aggregation(
                AggregationBuilders.terms("brand_agg").field("brand").size(5)
        );
        //4.发送请求
        SearchResponse response = client.search(request, RequestOptions.DEFAULT);
        //5.解析聚合结果
        Aggregations aggregations = response.getAggregations();
        //5.1.获取品牌聚合
        Terms brandTerms = aggregations.get("brand_agg");
        //5.2.获取聚合中的桶
        List<? extends Terms.Bucket> buckets = brandTerms.getBuckets();
        //5.3.遍历桶内数据
        for (Terms.Bucket bucket : buckets) {
            //5.4.获取桶内key
            String brand = bucket.getKeyAsString();
            System.out.print("brand = " + brand);
            long count = bucket.getDocCount();
            System.out.println("; count = " + count);
        }
    }

    @BeforeEach
    void setUp() {
        this.client = new RestHighLevelClient(RestClient.builder(
                HttpHost.create("http://127.0.0.1:9200")
        ));
    }

    @AfterEach
    void tearDown() throws IOException {
        this.client.close();
    }
}
