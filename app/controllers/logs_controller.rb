class LogsController < ApplicationController
    
  before_action :authenticate_user! 

  def intro
  end


  def graph
    @graph_mode = params[:graph_mode].presence || "date"

    # 曜日と番号の対応
    @weekdays = {
      "日曜日" => 0,
      "月曜日" => 1,
      "火曜日" => 2,
      "水曜日" => 3,
      "木曜日" => 4,
      "金曜日" => 5,
      "土曜日" => 6
    }

    @start_date = params[:start_date]
    @end_date = params[:end_date]
    @selected_weekdays = Array(params[:weekdays]).reject(&:blank?)

    @graph_month = params[:graph_month]
    @graph_day = params[:graph_day]

    @selected_tag_ids = Array(params[:tag_ids]).reject(&:blank?)
    @excluded_tag_ids = Array(params[:exclude_tag_ids]).reject(&:blank?)

    # 集計期間
    @graph_period = params[:graph_period].presence || "day"

    unless %w[day week month year].include?(@graph_period)
      @graph_period = "day"
    end

    @graph_period_label = {
      "day" => "日付",
      "week" => "週",
      "month" => "月",
      "year" => "年"
    }[@graph_period]

    # 数値型カラムを取得
    excluded_columns = %w[
      id
      user_id
      lat
      lng
      level
    ]

    @graph_options = Log.columns.select do |column|
      [:integer, :float].include?(column.type) &&
        !excluded_columns.include?(column.name)
    end

    adapter = ActiveRecord::Base.connection.adapter_name

    # データの基本条件
    logs = current_user.logs

    # 開始日による絞り込み
    if @start_date.present?
      start_date = Date.iso8601(@start_date)
      logs = logs.where(start_time: start_date.beginning_of_day..)
    end

    # 終了日による絞り込み
    if @end_date.present?
      end_date = Date.iso8601(@end_date)
      logs = logs.where(start_time: ..end_date.end_of_day)
    end

    # 日付の前後関係
    if @start_date.present? && @end_date.present? &&
      start_date > end_date
      logs = logs.none
    end

    # 毎年の同じ月日で絞り込み
    if @graph_month.present? && @graph_day.present?
      month = @graph_month.to_i
      day = @graph_day.to_i

      if (1..12).cover?(month) && (1..31).cover?(day)
        month_day = format("%02d-%02d", month, day)

        if adapter == "SQLite"
          month_day_sql = "strftime('%m-%d', start_time)"
        else
          month_day_sql = "TO_CHAR(start_time, 'MM-DD')"
        end

        logs = logs.where("#{month_day_sql} = ?", month_day)
      end
    end

    # 曜日による絞り込み
    if @selected_weekdays.present?

      adapter = ActiveRecord::Base.connection.adapter_name

      if adapter == "SQLite"
        weekday_sql = "CAST(strftime('%w', start_time) AS INTEGER)"
      elsif adapter == "PostgreSQL"
        weekday_sql = "EXTRACT(DOW FROM start_time)"
      end

      logs = logs.where(
        "#{weekday_sql} IN (?)",
        @selected_weekdays.map(&:to_i)
      )
    end

    # 含めるタグ
    if @selected_tag_ids.present?
      selected_tag_ids = @selected_tag_ids.map(&:to_i)

      logs = logs.joins(:tags)
                .where(tags: { id: selected_tag_ids })
                .distinct
    end

    # 除外するタグ
    if @excluded_tag_ids.present?
      excluded_logs = current_user.logs
                                  .joins(:tags)
                                  .where(tags: { id: @excluded_tag_ids.map(&:to_i) })
                                  .select(:id)

      logs = logs.where.not(id: excluded_logs)
    end

    # グラフ用データ
    @graph_data = {}
    @cross_data = {}

    # 単純集計の対象カラム
    @selected_graphs = @graph_options.map(&:name)

    # 集計期間に応じて平均を計算
    @selected_graphs.each do |column_name|

      target_logs = logs.where.not(column_name => nil)

      averages = case @graph_period
      when "week"
        target_logs.group_by_week(:start_time, series: false).average(column_name)

      when "month"
        target_logs.group_by_month(:start_time, series: false).average(column_name)

      when "year"
        target_logs.group_by_year(:start_time, series: false).average(column_name)

      else
        target_logs.group_by_day(:start_time, series: false).average(column_name)
      end

      # overallは基準値3を引く
      if column_name == "overall"
        averages = averages.transform_values { |value| value - 3 }
      end

      @graph_data[column_name] = averages
    end

    # クロス集計
    @cross_x = params[:cross_x].presence || "sleep"
    @cross_y = params[:cross_y].presence || "overall"
    @cross_interval = params[:cross_interval].presence || "30"

    valid_columns = @graph_options.map(&:name)

    if valid_columns.include?(@cross_x) &&
      valid_columns.include?(@cross_y) &&
      @cross_x != @cross_y

      interval = @cross_interval.to_f

      if interval > 0
        cross_logs = logs
          .where.not(@cross_x => nil)
          .where.not(@cross_y => nil)
          .pluck(@cross_x, @cross_y)

        grouped_data = cross_logs.group_by do |x_value, _|
          (x_value.to_f / interval).floor * interval
        end

        @cross_data = grouped_data.sort.map do |x_group, records|
          average = records.sum { |record| record[1].to_f } / records.size
          average -= 3 if @cross_y == "overall"

          ["#{x_group}〜#{x_group + interval}", average]
        end.to_h
      end
    end

    @graph_labels = {
      "overall" => "気分",
      "exercise" => "運動時間",
      "sleep" => "睡眠時間",
      "study" => "勉強時間"
    }

  end




  def index

      start = params[:start_date].present? ? Date.parse(params[:start_date]) : Date.today
      # カレンダー用の記録取得
      @calendar_date = params[:start_date].present? ? Date.parse(params[:start_date]) : Date.today
      @ca = current_user.logs
                    .where.not(start_time: nil)
                    .order(start_time: :asc)


    # 表示するカラム
    @display_columns = %w[
      title
      body
      start_time
      overall
      exercise
      sleep
    ]

    # 検索条件の保持
    @start_s = params[:start_s]
    @end_s = params[:end_s]
    @selected_weekdays = Array(params[:weekdays]).reject(&:blank?)
    @selected_tag_ids = Array(params[:tag_ids]).reject(&:blank?)
    @excluded_tag_ids = Array(params[:exclude_tag_ids]).reject(&:blank?)

    # 投稿取得
    @logs = current_user.logs
                      .includes(:tags, image_attachment: :blob)
                      .order(start_time: :asc)

    # 投稿取得
    @logs = current_user.logs
                      .includes(:tags, image_attachment: :blob)
                      .order(start_time: :asc)

    # 開始日による絞り込み
    if @start_s.present?
      start_s = Date.iso8601(@start_s)

      @logs = @logs.where(
        start_time: start_s.beginning_of_day..
      )
    end

    # 終了日による絞り込み
    if @end_s.present?
      end_s = Date.iso8601(@end_s)

      @logs = @logs.where(
        start_time: ..end_s.end_of_day
      )
    end                     

    # 月日検索
    if params[:month].present? && params[:day].present?

      month_day = format(
        "%02d-%02d",
        params[:month].to_i,
        params[:day].to_i
      )

      if ActiveRecord::Base.connection.adapter_name == "SQLite"
        month_day_sql = "strftime('%m-%d', start_time)"
      else
        month_day_sql = "TO_CHAR(start_time, 'MM-DD')"
      end

      @logs = @logs.where(
        "#{month_day_sql} = ?",
        month_day
      )
    end

    # 曜日検索（日曜=0、月曜=1 ... 土曜=6）
    if @selected_weekdays.present?

      if ActiveRecord::Base.connection.adapter_name == "SQLite"
        weekday_sql = "CAST(strftime('%w', start_time) AS INTEGER)"
      else
        weekday_sql = "EXTRACT(DOW FROM start_time)"
      end

      @logs = @logs.where(
        "#{weekday_sql} IN (?)",
        @selected_weekdays.map(&:to_i)
      )
    end

    # 含めるタグ（選択したタグのいずれかを含む）
    if @selected_tag_ids.present?
      @logs = @logs.joins(:tags)
                  .where(tags: { id: @selected_tag_ids })
                  .distinct
    end

    # 除外するタグ
    if @excluded_tag_ids.present?
      excluded_logs = current_user.logs
                                  .joins(:tags)
                                  .where(tags: { id: @excluded_tag_ids })
                                  .select(:id)

      @logs = @logs.where.not(id: excluded_logs)
    end

  end


  def new
    @log = Log.new
    start_date = params.fetch(:start_date, Date.today).to_date
    @ca = current_user.logs.where(
      'start_time <= ? AND (end_time >= ? OR end_time IS NULL)',
      start_date.end_of_month.end_of_week,
      start_date.beginning_of_month.beginning_of_week
    )
  end

  def create
    log = Log.new(log_params)

    log.user_id = current_user.id  #追記

    if log.save
    redirect_to action: "index"
    else
    redirect_to action: "new"
    end
  end

      

  def show
    start_date = params.fetch(:start_date, Date.today).to_date
    @ca = current_user.logs.where(
      'start_time <= ? AND (end_time >= ? OR end_time IS NULL)',
      start_date.end_of_month.end_of_week,
      start_date.beginning_of_month.beginning_of_week)
    @log = current_user.logs.find(params[:id])
    next_date = @log.start_time.to_date + 1.day


    previous_date = @log.start_time.to_date - 1.day

    @previous_log = Log.where(
      user: current_user,
      start_time: previous_date.beginning_of_day..previous_date.end_of_day
    ).order(:start_time).last

    @next_log = Log.where(
      user: current_user,
      start_time: next_date.beginning_of_day..next_date.end_of_day
    ).order(:start_time).first

  end

  def edit
    @log = current_user.logs.find(params[:id])
    start_date = params.fetch(:start_date, Date.today).to_date
    @ca = current_user.logs.where(
      'start_time <= ? AND (end_time >= ? OR end_time IS NULL)',
      start_date.end_of_month.end_of_week,
      start_date.beginning_of_month.beginning_of_week
    )
  end

  def update
    log = current_user.logs.find(params[:id])
    if log.update(log_params)
    redirect_to :action => "show", :id => log.id
    else
    redirect_to :action => "new"
    end
  end

  def destroy
    log = current_user.logs.find(params[:id])
    log.destroy
    redirect_to action: :index
  end


  private
  def log_params
    params.require(:log).permit(:title, :body, :start_time, :end_time, :overall, :level, :exercise, :sleep, :study, :image, :lat, :lng, tag_ids: [])
  end

end
