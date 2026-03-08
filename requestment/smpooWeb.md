在本机的 /smpoo_code/project/smpooWeb/ 路径下，开始网站项目的制作。
网站整体风格：
* 软件公司
* 页面美观、大气
* 页面风格：科技、现代、简洁
* 配色：高级灰，点缀色用橙色
* 企业信息（名称，地址，邮箱，电话等），版权所属，备案号，等内容，通过 script import static/ 目录下的 assets.json 文件提供。
* assets.json 文件中，不要保存明文，而是存储可逆的密文。明文存在于 src/constant/info.json 中。
* package.json 文件的 scripts 中，提供 build 命令，用于动态编译出加密的 static/assets.json 文件，而 html 的 script 中，再解密 assets.json
* 不使用任何第三方框架，使用原生的 html/css/js 来制作。
* script 采用 type=module 格式。
* 使用es6+语法，如 const/箭头函数等
* 代码分为 src 和 dist，src 存储源码， build 命令编译结果存入 dist， 同时 build 过程也需要将 static 目录处理到 dist 中去。
* 页面的页脚区域，需要一个快捷连接的入口区域，区域中未来会存在若干个快捷链接。
